import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../services/settings_store.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import 'app_data.dart';

/// 全局状态控制器：持有 [AppData]，把每次修改写到 [SettingsStore]。
///
/// 界面只读 [data]，通过下面的 `set*` / `recordWin` / `saveGame` 修改。
/// 存储失败不会影响游戏进行（下次修改会重试）。
class SettingsController extends ChangeNotifier {
  SettingsController({
    AppData? initialData,
    AppLanguage systemLanguage = AppLanguage.zhHans,
    this.store,
  }) : _data = initialData ?? AppData.initial(language: systemLanguage);

  /// 从存储读取初始数据；读不到或解析失败时按系统语言初始化。
  static Future<SettingsController> load({
    required SettingsStore store,
    required AppLanguage systemLanguage,
  }) async {
    AppData data;
    try {
      final String? raw = await store.read();
      if (raw == null || raw.trim().isEmpty) {
        data = AppData.initial(language: systemLanguage);
      } else {
        data = AppData.fromJson(
          jsonDecode(raw),
          fallbackLanguage: systemLanguage,
        );
      }
    } catch (_) {
      data = AppData.initial(language: systemLanguage);
    }
    return SettingsController(
      initialData: data,
      systemLanguage: systemLanguage,
      store: store,
    );
  }

  final SettingsStore? store;
  AppData _data;
  bool _battleDebugMode = false;

  AppData get data => _data;

  ThemeMode get themeMode => _data.themeMode;
  AppLanguage get language => _data.language;
  Difficulty get defaultDifficulty => _data.defaultDifficulty;
  bool get highlightSame => _data.highlightSame;
  bool get highlightPeers => _data.highlightPeers;
  int get battleColor1 => _data.battleColor1;
  int get battleColor2 => _data.battleColor2;
  bool get welcomed => _data.welcomed;
  bool get allGridsUnlocked => _data.allGridsUnlocked;

  /// 调试用：三击版本号后临时解除对战模式的平台与屏幕尺寸限制（不写入存档）。
  bool get battleDebugMode => _battleDebugMode;

  void activateBattleDebugMode() {
    if (_battleDebugMode) return;
    _battleDebugMode = true;
    notifyListeners();
  }

  int winsOf(GridSize size) => _data.winsOf(size);
  bool isUnlocked(GridSize size) => _data.isUnlocked(size);
  int? bestTime(GridSize size, Difficulty difficulty) =>
      _data.bestTime(size, difficulty);
  int? overallBest(GridSize size) => _data.overallBest(size);
  GameState? savedGame(GridSize size) => _data.savedGame(size);

  int variantWinsOf(SudokuVariant variant) => _data.variantWinsOf(variant);
  int? variantBestTime(SudokuVariant variant, Difficulty difficulty) =>
      _data.variantBestTime(variant, difficulty);
  GameState? savedVariantGame(SudokuVariant variant) =>
      _data.savedVariantGame(variant);

  Future<void> setThemeMode(ThemeMode mode) {
    if (mode == _data.themeMode) return Future<void>.value();
    return _update(_data.copyWith(themeMode: mode));
  }

  Future<void> setLanguage(AppLanguage language) {
    if (language == _data.language) return Future<void>.value();
    return _update(_data.copyWith(language: language));
  }

  Future<void> setDefaultDifficulty(Difficulty difficulty) {
    if (difficulty == _data.defaultDifficulty) return Future<void>.value();
    return _update(_data.copyWith(defaultDifficulty: difficulty));
  }

  Future<void> setHighlightSame(bool value) {
    if (value == _data.highlightSame) return Future<void>.value();
    return _update(_data.copyWith(highlightSame: value));
  }

  Future<void> setHighlightPeers(bool value) {
    if (value == _data.highlightPeers) return Future<void>.value();
    return _update(_data.copyWith(highlightPeers: value));
  }

  /// 设置对战双方颜色（ARGB）。
  Future<void> setBattleColors(int player1, int player2) {
    if (player1 == _data.battleColor1 && player2 == _data.battleColor2) {
      return Future<void>.value();
    }
    return _update(
      _data.copyWith(battleColor1: player1, battleColor2: player2),
    );
  }

  /// 标记欢迎引导已展示。
  Future<void> markWelcomed() {
    if (_data.welcomed) return Future<void>.value();
    return _update(_data.copyWith(welcomed: true));
  }

  /// 解除全部宫格解锁限制。
  Future<void> unlockAllGrids() {
    if (_data.allGridsUnlocked) return Future<void>.value();
    return _update(_data.copyWith(allGridsUnlocked: true));
  }

  /// 保存未完成对局（已完成或 null 会清除该宫格存档）。
  ///
  /// 变体对局按 `state.variant` 存入独立的变体存档表。
  Future<void> saveGame(GameState? state) {
    if (state == null) return Future<void>.value();
    final SudokuVariant? variant = state.variant;
    if (variant != null) {
      if (state.solved && !_data.variantGames.containsKey(variant)) {
        return Future<void>.value();
      }
      return _update(_data.withVariantGame(variant, state));
    }
    if (state.solved && !_data.games.containsKey(state.size)) {
      return Future<void>.value();
    }
    return _update(_data.withGame(state.size, state));
  }

  /// 清掉某宫格的对局存档。
  Future<void> clearGame(GridSize size) {
    if (!_data.games.containsKey(size)) return Future<void>.value();
    return _update(_data.withGame(size, null));
  }

  /// 清掉某变体的对局存档。
  Future<void> clearVariantGame(SudokuVariant variant) {
    if (!_data.variantGames.containsKey(variant)) return Future<void>.value();
    return _update(_data.withVariantGame(variant, null));
  }

  /// 记录一次高阶变体通关，返回新数据以及是否刷新纪录。
  Future<WinResult> recordVariantWin({
    required SudokuVariant variant,
    required Difficulty difficulty,
    required int seconds,
  }) async {
    final WinResult result = _data.recordVariantWin(
      variant: variant,
      difficulty: difficulty,
      seconds: seconds,
    );
    await _update(result.data);
    return WinResult(
      data: _data,
      isNewBest: result.isNewBest,
      newlyUnlocked: null,
    );
  }

  /// 记录一次通关，返回新数据以及是否刷新纪录 / 解锁新宫格。
  Future<WinResult> recordWin({
    required GridSize size,
    required Difficulty difficulty,
    required int seconds,
  }) async {
    final WinResult result = _data.recordWin(
      size: size,
      difficulty: difficulty,
      seconds: seconds,
    );
    await _update(result.data);
    return WinResult(
      data: _data,
      isNewBest: result.isNewBest,
      newlyUnlocked: result.newlyUnlocked,
    );
  }

  /// 清空最佳用时与最近通关记录。
  Future<void> clearBestTimes() => _update(_data.clearBestTimes());

  /// 重置解锁进度、纪录与对局存档（保留外观 / 语言 / 偏好设置）。
  Future<void> resetProgress() => _update(_data.resetProgress());

  Future<void> _update(AppData next) async {
    _data = next;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final SettingsStore? store = this.store;
    if (store == null) return;
    try {
      await store.write(jsonEncode(_data.toJson()));
    } catch (_) {
      // 持久化失败不应影响游戏进行，下次修改会重试。
    }
  }
}
