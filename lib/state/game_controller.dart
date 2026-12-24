import 'dart:async';

import 'package:flutter/foundation.dart';

import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../sudoku/variant_logic.dart';
import 'app_data.dart';
import 'settings_controller.dart';

/// 一局对局的运行时控制器：计时、输入、撤销、提示与存档。
///
/// 每次状态变化都会通知界面，并把未完成对局写入 [SettingsController]；
/// 解开后停止计时并记录通关结果（[winResult]）。
class GameController extends ChangeNotifier {
  GameController({required this.settings, required GameState initialState})
    : _state = initialState {
    if (!_state.solved) _startTimer();
  }

  /// 用新题目开局。
  factory GameController.newGame({
    required SettingsController settings,
    required Puzzle puzzle,
  }) {
    return GameController(
      settings: settings,
      initialState: createState(puzzle),
    );
  }

  /// 用高阶变体题目开局。
  factory GameController.newVariantGame({
    required SettingsController settings,
    required VariantPuzzle puzzle,
  }) {
    return GameController(
      settings: settings,
      initialState: createVariantState(puzzle),
    );
  }

  final SettingsController settings;
  GameState _state;
  final List<GameState> _undoStack = <GameState>[];
  Timer? _timer;
  WinResult? _winResult;
  (int, int)? _lastHintCell;
  bool _finishing = false;
  bool _disposed = false;
  bool _discardOnDispose = false;

  GameState get state => _state;
  GridSize get size => _state.size;
  SudokuVariant? get variant => _state.variant;
  Difficulty get difficulty => _state.difficulty;
  int get elapsed => _state.elapsed;
  bool get solved => _state.solved;
  bool get canUndo => _undoStack.isNotEmpty && !_state.solved;
  WinResult? get winResult => _winResult;
  (int, int)? get lastHintCell => _lastHintCell;
  int? get bestTime {
    final SudokuVariant? currentVariant = _state.variant;
    if (currentVariant != null) {
      return settings.variantBestTime(currentVariant, difficulty);
    }
    return settings.bestTime(size, difficulty);
  }

  bool get highlightSame => settings.highlightSame;
  bool get highlightPeers => settings.highlightPeers;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    if (_state.solved || _disposed) return;
    _state = _state.copyWith(elapsed: _state.elapsed + 1);
    notifyListeners();
    unawaited(settings.saveGame(_state));
  }

  void _pushUndo(GameState previous) {
    _undoStack.add(previous);
    if (_undoStack.length > kUndoLimit) {
      _undoStack.removeAt(0);
    }
  }

  void _persist() {
    unawaited(settings.saveGame(_state));
  }

  void _setState(GameState next, {bool pushUndo = true}) {
    if (pushUndo) _pushUndo(_state);
    _state = next;
    notifyListeners();
    _persist();
  }

  /// 在当前选中格填入数字（候选模式下走候选逻辑，由界面决定调用哪个）。
  Future<void> enterDigit(int r, int c, int v) async {
    if (_state.solved) return;
    final GameState next = fillCell(_state, r, c, v);
    if (identical(next, _state)) return;
    _setState(next);
    if (next.solved) await _complete();
  }

  /// 切换候选数字。
  void inputNote(int r, int c, int v) {
    if (_state.solved) return;
    final GameState next = toggleNote(_state, r, c, v);
    if (identical(next, _state)) return;
    _setState(next);
  }

  /// 擦除：有数字时清除数字，否则清空该格候选。
  void erase(int r, int c) {
    if (_state.solved) return;
    GameState next = eraseCell(_state, r, c);
    if (identical(next, _state)) {
      next = clearCellNotes(_state, r, c);
    }
    if (identical(next, _state)) return;
    _setState(next);
  }

  /// 撤销上一步（保持当前计时与难度）。
  bool undo() {
    if (!canUndo) return false;
    final GameState previous = _undoStack.removeLast();
    _state = previous.copyWith(elapsed: _state.elapsed, solved: false);
    notifyListeners();
    _persist();
    return true;
  }

  /// 提示：随机填入一个正确数字。返回是否填入成功。
  Future<bool> hint({SudokuRng? rng}) async {
    if (_state.solved) return false;
    final HintResult result = hintCell(_state, rng: rng);
    if (result.cell == null) return false;
    _lastHintCell = result.cell;
    _setState(result.state);
    if (result.state.solved) await _complete();
    return true;
  }

  /// 切换本局难度分类（只影响通关记录归属）。
  void setDifficulty(Difficulty difficulty) {
    if (difficulty == _state.difficulty || _state.solved) return;
    _state = GameState(
      size: _state.size,
      puzzle: _state.puzzle,
      solution: _state.solution,
      grid: _state.grid,
      notes: _state.notes,
      difficulty: difficulty,
      elapsed: _state.elapsed,
      solved: _state.solved,
      variant: _state.variant,
      spec: _state.spec,
    );
    notifyListeners();
    _persist();
  }

  /// 重新开始当前题目：清空填写与候选，计时归零，撤销栈清空。
  void restart() {
    _stopTimer();
    _undoStack.clear();
    _winResult = null;
    _lastHintCell = null;
    _finishing = false;
    _state = resetState(_state);
    if (!_state.solved) _startTimer();
    notifyListeners();
    _persist();
  }

  Future<void> _complete() async {
    if (_finishing) return;
    _finishing = true;
    _stopTimer();
    final int seconds = _state.elapsed;
    final SudokuVariant? currentVariant = _state.variant;
    final WinResult result = currentVariant != null
        ? await settings.recordVariantWin(
            variant: currentVariant,
            difficulty: _state.difficulty,
            seconds: seconds,
          )
        : await settings.recordWin(
            size: _state.size,
            difficulty: _state.difficulty,
            seconds: seconds,
          );
    if (_disposed) return;
    _winResult = result;
    notifyListeners();
  }

  /// 放弃本局：之后 [dispose] 不再保存当前进度（用于开始新游戏）。
  void discard() {
    _discardOnDispose = true;
    _stopTimer();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    if (!_discardOnDispose && !_state.solved) {
      // dispose 可能发生在 widget 树 finalize 阶段，此时同步 notifyListeners
      // 会触发“widget tree was locked”。把最终落盘推迟到当前帧结束后的微任务。
      final GameState last = _state;
      scheduleMicrotask(() => unawaited(settings.saveGame(last)));
    }
    super.dispose();
  }
}
