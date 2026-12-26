import 'dart:async';

import 'package:flutter/foundation.dart';

import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../sudoku/variant_logic.dart';
import 'settings_controller.dart';

/// 对战结果：率先完成的一方获胜。
enum BattleWinner { player1, player2 }

/// 一次对战的结果。
@immutable
class BattleOutcome {
  const BattleOutcome({
    required this.player1Time,
    required this.player1Steps,
    required this.player2Time,
    required this.player2Steps,
    required this.winner,
  });

  final int player1Time;
  final int player1Steps;
  final int player2Time;
  final int player2Steps;
  final BattleWinner winner;

  /// 获胜玩家编号（1 / 2）。
  int get winnerPlayer => winner == BattleWinner.player1 ? 1 : 2;
}

class _UndoEntry {
  const _UndoEntry(this.state, this.steps);

  final GameState state;
  final int steps;
}

/// 单侧玩家的对战状态：棋盘、选中格、候选模式、步骤数与撤销栈。
class BattleSide {
  BattleSide._(this.state, this.selected);

  GameState state;
  (int, int)? selected;
  bool notesMode = false;
  int steps = 0;
  final List<_UndoEntry> _undoStack = <_UndoEntry>[];

  int get elapsed => state.elapsed;
  bool get solved => state.solved;
  bool get canUndo => _undoStack.isNotEmpty && !state.solved;

  void _pushUndo() {
    _undoStack.add(_UndoEntry(state, steps));
    if (_undoStack.length > kUndoLimit) {
      _undoStack.removeAt(0);
    }
  }

  _UndoEntry? _popUndo() {
    if (_undoStack.isEmpty) return null;
    return _undoStack.removeLast();
  }

  void _clearUndo() => _undoStack.clear();
}

/// 本地双人对战控制器：双方共享同一道题，各自计时、计步并独立操作。
///
/// 任一方率先解开即结束对战并给出 [outcome]。
class BattleController extends ChangeNotifier {
  BattleController.classic({
    required SettingsController settings,
    required Puzzle puzzle,
  }) : this._(settings, createState(puzzle), createState(puzzle));

  BattleController.variant({
    required SettingsController settings,
    required VariantPuzzle puzzle,
  }) : this._(settings, createVariantState(puzzle), createVariantState(puzzle));

  BattleController._(
    this.settings,
    GameState player1State,
    GameState player2State,
  ) : _player1 = BattleSide._(player1State, _firstEmpty(player1State)),
      _player2 = BattleSide._(player2State, _firstEmpty(player2State)) {
    _startTimer();
  }

  final SettingsController settings;
  final BattleSide _player1;
  final BattleSide _player2;

  Timer? _timer;
  bool _disposed = false;

  BattleSide get player1 => _player1;
  BattleSide get player2 => _player2;
  BattleSide sideOf(int player) => player == 1 ? _player1 : _player2;

  bool get finished => _player1.solved || _player2.solved;
  int get elapsed1 => _player1.elapsed;
  int get elapsed2 => _player2.elapsed;
  int get steps1 => _player1.steps;
  int get steps2 => _player2.steps;

  bool get highlightSame => settings.highlightSame;
  bool get highlightPeers => settings.highlightPeers;

  BattleOutcome? get outcome {
    if (!finished) return null;
    return BattleOutcome(
      player1Time: _player1.elapsed,
      player1Steps: _player1.steps,
      player2Time: _player2.elapsed,
      player2Steps: _player2.steps,
      winner: _player1.solved ? BattleWinner.player1 : BattleWinner.player2,
    );
  }

  static (int, int)? _firstEmpty(GameState state) {
    for (int r = 0; r < state.size.size; r++) {
      for (int c = 0; c < state.size.size; c++) {
        if (state.grid[r][c] == 0) return (r, c);
      }
    }
    return null;
  }

  Set<int> conflictsOf(int player) {
    final GameState state = sideOf(player).state;
    final VariantSpec? spec = state.spec;
    if (state.variant != null && spec != null) {
      return variantConflictSet(state.grid, spec);
    }
    return conflictSet(state.grid);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    if (_disposed || finished) return;
    bool changed = false;
    if (!_player1.solved) {
      _player1.state = _player1.state.copyWith(
        elapsed: _player1.state.elapsed + 1,
      );
      changed = true;
    }
    if (!_player2.solved) {
      _player2.state = _player2.state.copyWith(
        elapsed: _player2.state.elapsed + 1,
      );
      changed = true;
    }
    if (!changed) {
      _stopTimer();
      return;
    }
    notifyListeners();
  }

  void select(int player, int r, int c) {
    if (_disposed || finished) return;
    final BattleSide side = sideOf(player);
    if (side.solved) return;
    side.selected = (r, c);
    notifyListeners();
  }

  void toggleNotes(int player) {
    if (_disposed || finished) return;
    final BattleSide side = sideOf(player);
    if (side.solved) return;
    side.notesMode = !side.notesMode;
    notifyListeners();
  }

  /// 在当前选中格输入数字（候选模式下切换候选）。
  void enterDigit(int player, int value) {
    if (_disposed || finished) return;
    final BattleSide side = sideOf(player);
    if (side.solved) return;
    final (int, int)? selected = side.selected;
    if (selected == null) return;
    final (int r, int c) = selected;
    final bool notes = side.notesMode;
    final GameState next = notes
        ? toggleNote(side.state, r, c, value)
        : fillCell(side.state, r, c, value);
    if (identical(next, side.state)) return;
    side._pushUndo();
    side.state = next;
    if (!notes) side.steps += 1;
    if (finished) _stopTimer();
    notifyListeners();
  }

  /// 擦除当前选中格：有数字清数字，否则清候选。
  void erase(int player) {
    if (_disposed || finished) return;
    final BattleSide side = sideOf(player);
    if (side.solved) return;
    final (int, int)? selected = side.selected;
    if (selected == null) return;
    final (int r, int c) = selected;
    GameState next = eraseCell(side.state, r, c);
    if (identical(next, side.state)) {
      next = clearCellNotes(side.state, r, c);
    }
    if (identical(next, side.state)) return;
    side._pushUndo();
    side.state = next;
    notifyListeners();
  }

  /// 撤销该玩家上一步（步骤数同步回退，保持当前计时）。
  bool undo(int player) {
    if (_disposed || finished) return false;
    final BattleSide side = sideOf(player);
    if (!side.canUndo) return false;
    final _UndoEntry? entry = side._popUndo();
    if (entry == null) return false;
    side.state = entry.state.copyWith(
      elapsed: side.state.elapsed,
      solved: false,
    );
    side.steps = entry.steps;
    notifyListeners();
    return true;
  }

  void resetForRestart() {
    _player1._clearUndo();
    _player2._clearUndo();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTimer();
    super.dispose();
  }
}
