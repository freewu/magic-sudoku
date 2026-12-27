import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';
import '../sudoku/variant_data.dart';
import '../theme/battle_colors.dart';

/// 一条通关记录。
@immutable
class RecentRecord {
  const RecentRecord({
    required this.size,
    required this.difficulty,
    required this.seconds,
    required this.at,
    this.variant,
  });

  final GridSize size;
  final Difficulty difficulty;
  final int seconds;

  /// 通关时间（毫秒时间戳）。
  final int at;

  /// 高阶变体类型；null 表示经典数独。
  final SudokuVariant? variant;

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(at);

  Map<String, Object?> toJson() => <String, Object?>{
    'size': size.size,
    'difficulty': difficulty.code,
    'seconds': seconds,
    'at': at,
    if (variant != null) 'variant': variant!.code,
  };

  static RecentRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawSize = raw['size'];
    final GridSize? size = rawSize is int
        ? GridSize.fromSize(rawSize)
        : rawSize is String
        ? GridSize.fromCode(rawSize)
        : null;
    final Difficulty? difficulty = Difficulty.fromCode(
      raw['difficulty']?.toString(),
    );
    final Object? seconds = raw['seconds'];
    final Object? at = raw['at'];
    if (size == null ||
        difficulty == null ||
        seconds is! num ||
        !seconds.isFinite ||
        seconds < 0) {
      return null;
    }
    SudokuVariant? variant;
    final Object? rawVariant = raw['variant'];
    if (rawVariant != null) {
      variant = SudokuVariant.fromCode(rawVariant.toString());
      if (variant == null) return null;
    }
    final int timestamp = at is num && at.isFinite
        ? at.toInt()
        : DateTime.now().millisecondsSinceEpoch;
    return RecentRecord(
      size: size,
      difficulty: difficulty,
      seconds: seconds.floor(),
      at: timestamp,
      variant: variant,
    );
  }
}

/// 记录胜利后的结果：新数据、是否刷新纪录、是否新解锁宫格。
@immutable
class WinResult {
  const WinResult({
    required this.data,
    required this.isNewBest,
    required this.newlyUnlocked,
  });

  final AppData data;
  final bool isNewBest;

  /// 本次通关新解锁的宫格（未触发解锁时为 null）。
  final GridSize? newlyUnlocked;

  /// 本次通关解锁的下一档宫格：即 [GameState.size] 的下一档，
  /// 用于完成弹窗提示。
  GridSize? get unlockedNext => newlyUnlocked;
}

/// 应用全部持久化数据：进度、纪录、对局存档与设置。
///
/// 不可变值对象；所有修改都通过 `copyWith` / 专用方法返回新实例，
/// 便于 [SettingsController] 统一落盘并在测试里直接比较。
@immutable
class AppData {
  const AppData({
    required this.themeMode,
    required this.language,
    required this.defaultDifficulty,
    required this.highlightSame,
    required this.highlightPeers,
    required this.welcomed,
    required this.allGridsUnlocked,
    required this.wins,
    required this.bestTimes,
    required this.recent,
    required this.games,
    required this.variantWins,
    required this.variantBestTimes,
    required this.variantGames,
    this.battleColor1 = kBattleColor1Default,
    this.battleColor2 = kBattleColor2Default,
  });

  /// 初始数据：未通关、默认设置。
  factory AppData.initial({AppLanguage language = AppLanguage.zhHans}) {
    return AppData(
      themeMode: ThemeMode.system,
      language: language,
      defaultDifficulty: kDefaultDifficulty,
      highlightSame: true,
      highlightPeers: true,
      welcomed: false,
      allGridsUnlocked: false,
      wins: <GridSize, int>{for (final GridSize size in GridSize.all) size: 0},
      bestTimes: const <GridSize, Map<Difficulty, int>>{},
      recent: const <RecentRecord>[],
      games: const <GridSize, GameState>{},
      variantWins: const <SudokuVariant, int>{},
      variantBestTimes: const <SudokuVariant, Map<Difficulty, int>>{},
      variantGames: const <SudokuVariant, GameState>{},
    );
  }

  final ThemeMode themeMode;
  final AppLanguage language;
  final Difficulty defaultDifficulty;
  final bool highlightSame;
  final bool highlightPeers;

  /// 对战模式玩家 1 的颜色（ARGB）。
  final int battleColor1;

  /// 对战模式玩家 2 的颜色（ARGB）。
  final int battleColor2;

  /// 是否已经看过首次进入的欢迎引导。
  final bool welcomed;

  /// 是否已解除宫格解锁限制。
  final bool allGridsUnlocked;

  /// 各宫格累计通关局数（用于解锁）。
  final Map<GridSize, int> wins;

  /// 各宫格各难度的最佳用时（秒）。
  final Map<GridSize, Map<Difficulty, int>> bestTimes;

  /// 最近通关记录（最新在前，最多 [kMaxRecentRecords] 条）。
  final List<RecentRecord> recent;

  /// 各宫格未完成的对局存档。
  final Map<GridSize, GameState> games;

  /// 各高阶变体累计通关局数。
  final Map<SudokuVariant, int> variantWins;

  /// 各高阶变体各难度的最佳用时（秒）。
  final Map<SudokuVariant, Map<Difficulty, int>> variantBestTimes;

  /// 各高阶变体未完成的对局存档。
  final Map<SudokuVariant, GameState> variantGames;

  int winsOf(GridSize size) => wins[size] ?? 0;

  int variantWinsOf(SudokuVariant variant) => variantWins[variant] ?? 0;

  /// 指定变体 / 难度的最佳用时（秒）。
  int? variantBestTime(SudokuVariant variant, Difficulty difficulty) =>
      variantBestTimes[variant]?[difficulty];

  /// 指定变体的未完成对局存档。
  GameState? savedVariantGame(SudokuVariant variant) {
    final GameState? state = variantGames[variant];
    if (state == null || state.variant != variant || state.solved) return null;
    return state;
  }

  /// 是否已解锁：4×4 默认解锁；其余需在上一档完成 [kUnlockWins] 局。
  bool isUnlocked(GridSize size) {
    if (allGridsUnlocked) return true;
    final GridSize? previous = size.previous;
    if (previous == null) return true;
    return winsOf(previous) >= kUnlockWins;
  }

  /// 解锁下一档还差几局（已解锁或没有下一档时为 0）。
  int remainingToNext(GridSize size) {
    if (allGridsUnlocked) return 0;
    final GridSize? next = size.next;
    if (next == null) return 0;
    final int need = kUnlockWins - winsOf(size);
    return need < 0 ? 0 : need;
  }

  /// 指定宫格 / 难度的最佳用时（秒）。
  int? bestTime(GridSize size, Difficulty difficulty) =>
      bestTimes[size]?[difficulty];

  /// 指定宫格的全部难度最佳用时（缺失难度为 null）。
  Map<Difficulty, int?> bestTimesOf(GridSize size) => <Difficulty, int?>{
    for (final Difficulty difficulty in Difficulty.all)
      difficulty: bestTime(size, difficulty),
  };

  /// 指定宫格的历史最佳（任意难度中的最小值）。
  int? overallBest(GridSize size) {
    final Map<Difficulty, int>? map = bestTimes[size];
    if (map == null || map.isEmpty) return null;
    return map.values.reduce((int a, int b) => a < b ? a : b);
  }

  int get classicWins =>
      wins.values.fold<int>(0, (int sum, int count) => sum + count);

  int get totalVariantWins =>
      variantWins.values.fold<int>(0, (int sum, int count) => sum + count);

  int get totalWins => classicWins + totalVariantWins;

  /// 各宫格已解锁的存档对局（只保留仍解锁的宫格）。
  GameState? savedGame(GridSize size) {
    if (!isUnlocked(size)) return null;
    return games[size];
  }

  AppData copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    Difficulty? defaultDifficulty,
    bool? highlightSame,
    bool? highlightPeers,
    int? battleColor1,
    int? battleColor2,
    bool? welcomed,
    bool? allGridsUnlocked,
    Map<GridSize, int>? wins,
    Map<GridSize, Map<Difficulty, int>>? bestTimes,
    List<RecentRecord>? recent,
    Map<GridSize, GameState>? games,
    Map<SudokuVariant, int>? variantWins,
    Map<SudokuVariant, Map<Difficulty, int>>? variantBestTimes,
    Map<SudokuVariant, GameState>? variantGames,
  }) {
    return AppData(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      defaultDifficulty: defaultDifficulty ?? this.defaultDifficulty,
      highlightSame: highlightSame ?? this.highlightSame,
      highlightPeers: highlightPeers ?? this.highlightPeers,
      battleColor1: battleColor1 ?? this.battleColor1,
      battleColor2: battleColor2 ?? this.battleColor2,
      welcomed: welcomed ?? this.welcomed,
      allGridsUnlocked: allGridsUnlocked ?? this.allGridsUnlocked,
      wins: wins ?? this.wins,
      bestTimes: bestTimes ?? this.bestTimes,
      recent: recent ?? this.recent,
      games: games ?? this.games,
      variantWins: variantWins ?? this.variantWins,
      variantBestTimes: variantBestTimes ?? this.variantBestTimes,
      variantGames: variantGames ?? this.variantGames,
    );
  }

  /// 写入 / 清除某宫格的对局存档。
  AppData withGame(GridSize size, GameState? state) {
    final Map<GridSize, GameState> next = Map<GridSize, GameState>.of(games);
    if (state == null || state.solved) {
      next.remove(size);
    } else {
      next[size] = state;
    }
    return copyWith(games: Map<GridSize, GameState>.unmodifiable(next));
  }

  /// 写入 / 清除某变体的对局存档。
  AppData withVariantGame(SudokuVariant variant, GameState? state) {
    final Map<SudokuVariant, GameState> next = Map<SudokuVariant, GameState>.of(
      variantGames,
    );
    if (state == null || state.solved) {
      next.remove(variant);
    } else {
      next[variant] = state;
    }
    return copyWith(
      variantGames: Map<SudokuVariant, GameState>.unmodifiable(next),
    );
  }

  /// 记录一次通关：累计胜场、更新最佳用时与最近记录、清掉该宫格存档。
  ///
  /// 返回新数据与是否刷新纪录、是否解锁了下一档宫格。
  WinResult recordWin({
    required GridSize size,
    required Difficulty difficulty,
    required int seconds,
    DateTime? at,
  }) {
    final int elapsed = seconds < 0 ? 0 : seconds;
    final Map<GridSize, int> nextWins = Map<GridSize, int>.of(wins);
    nextWins[size] = winsOf(size) + 1;

    final Map<GridSize, Map<Difficulty, int>> nextBest =
        <GridSize, Map<Difficulty, int>>{
          for (final MapEntry<GridSize, Map<Difficulty, int>> entry
              in bestTimes.entries)
            entry.key: Map<Difficulty, int>.of(entry.value),
        };
    final Map<Difficulty, int> sizeBest = nextBest.putIfAbsent(
      size,
      () => <Difficulty, int>{},
    );
    final int? previousBest = sizeBest[difficulty];
    final bool isNewBest = previousBest == null || elapsed < previousBest;
    if (isNewBest) sizeBest[difficulty] = elapsed;

    final List<RecentRecord> nextRecent = <RecentRecord>[
      RecentRecord(
        size: size,
        difficulty: difficulty,
        seconds: elapsed,
        at: (at ?? DateTime.now()).millisecondsSinceEpoch,
      ),
      ...recent,
    ];
    if (nextRecent.length > kMaxRecentRecords) {
      nextRecent.removeRange(kMaxRecentRecords, nextRecent.length);
    }

    final Map<GridSize, GameState> nextGames = Map<GridSize, GameState>.of(
      games,
    )..remove(size);

    final AppData next = copyWith(
      wins: Map<GridSize, int>.unmodifiable(nextWins),
      bestTimes: Map<GridSize, Map<Difficulty, int>>.unmodifiable(
        nextBest.map(
          (GridSize key, Map<Difficulty, int> value) =>
              MapEntry<GridSize, Map<Difficulty, int>>(
                key,
                Map<Difficulty, int>.unmodifiable(value),
              ),
        ),
      ),
      recent: List<RecentRecord>.unmodifiable(nextRecent),
      games: Map<GridSize, GameState>.unmodifiable(nextGames),
    );

    final GridSize? nextSize = size.next;
    final GridSize? newlyUnlocked =
        nextSize != null && !isUnlocked(nextSize) && next.isUnlocked(nextSize)
        ? nextSize
        : null;
    return WinResult(
      data: next,
      isNewBest: isNewBest,
      newlyUnlocked: newlyUnlocked,
    );
  }

  /// 记录一次高阶变体通关：累计胜场、更新最佳用时与最近记录、清掉该变体存档。
  WinResult recordVariantWin({
    required SudokuVariant variant,
    required Difficulty difficulty,
    required int seconds,
    DateTime? at,
  }) {
    final int elapsed = seconds < 0 ? 0 : seconds;
    final Map<SudokuVariant, int> nextWins = Map<SudokuVariant, int>.of(
      variantWins,
    );
    nextWins[variant] = variantWinsOf(variant) + 1;

    final Map<SudokuVariant, Map<Difficulty, int>> nextBest =
        <SudokuVariant, Map<Difficulty, int>>{
          for (final MapEntry<SudokuVariant, Map<Difficulty, int>> entry
              in variantBestTimes.entries)
            entry.key: Map<Difficulty, int>.of(entry.value),
        };
    final Map<Difficulty, int> variantBest = nextBest.putIfAbsent(
      variant,
      () => <Difficulty, int>{},
    );
    final int? previousBest = variantBest[difficulty];
    final bool isNewBest = previousBest == null || elapsed < previousBest;
    if (isNewBest) variantBest[difficulty] = elapsed;

    final List<RecentRecord> nextRecent = <RecentRecord>[
      RecentRecord(
        size: kVariantSize,
        difficulty: difficulty,
        seconds: elapsed,
        at: (at ?? DateTime.now()).millisecondsSinceEpoch,
        variant: variant,
      ),
      ...recent,
    ];
    if (nextRecent.length > kMaxRecentRecords) {
      nextRecent.removeRange(kMaxRecentRecords, nextRecent.length);
    }

    final Map<SudokuVariant, GameState> nextGames =
        Map<SudokuVariant, GameState>.of(variantGames)..remove(variant);

    final AppData next = copyWith(
      variantWins: Map<SudokuVariant, int>.unmodifiable(nextWins),
      variantBestTimes: Map<SudokuVariant, Map<Difficulty, int>>.unmodifiable(
        nextBest.map(
          (SudokuVariant key, Map<Difficulty, int> value) =>
              MapEntry<SudokuVariant, Map<Difficulty, int>>(
                key,
                Map<Difficulty, int>.unmodifiable(value),
              ),
        ),
      ),
      recent: List<RecentRecord>.unmodifiable(nextRecent),
      variantGames: Map<SudokuVariant, GameState>.unmodifiable(nextGames),
    );
    return WinResult(data: next, isNewBest: isNewBest, newlyUnlocked: null);
  }

  /// 清空最佳用时与最近通关记录，不影响解锁进度与对局存档。
  AppData clearBestTimes() {
    return copyWith(
      bestTimes: const <GridSize, Map<Difficulty, int>>{},
      variantBestTimes: const <SudokuVariant, Map<Difficulty, int>>{},
      recent: const <RecentRecord>[],
    );
  }

  /// 重置进度：清空胜场、纪录、对局存档，保留外观 / 语言 / 偏好设置。
  AppData resetProgress() {
    return AppData.initial(language: language).copyWith(
      themeMode: themeMode,
      defaultDifficulty: defaultDifficulty,
      highlightSame: highlightSame,
      highlightPeers: highlightPeers,
      battleColor1: battleColor1,
      battleColor2: battleColor2,
      welcomed: true,
      allGridsUnlocked: allGridsUnlocked,
    );
  }

  // ==================== JSON 序列化 ====================

  Map<String, Object?> toJson() => <String, Object?>{
    'version': 1,
    'themeMode': switch (themeMode) {
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
    },
    'language': language.code,
    'defaultDifficulty': defaultDifficulty.code,
    'highlightSame': highlightSame,
    'highlightPeers': highlightPeers,
    'battleColor1': battleColor1,
    'battleColor2': battleColor2,
    'welcomed': welcomed,
    'allGridsUnlocked': allGridsUnlocked,
    'wins': <String, Object?>{
      for (final MapEntry<GridSize, int> entry in wins.entries)
        entry.key.code: entry.value,
    },
    'bestTimes': <String, Object?>{
      for (final MapEntry<GridSize, Map<Difficulty, int>> entry
          in bestTimes.entries)
        entry.key.code: <String, Object?>{
          for (final MapEntry<Difficulty, int> best in entry.value.entries)
            best.key.code: best.value,
        },
    },
    'recent': recent.map((RecentRecord r) => r.toJson()).toList(),
    'games': <String, Object?>{
      for (final MapEntry<GridSize, GameState> entry in games.entries)
        entry.key.code: entry.value.toJson(),
    },
    'variantWins': <String, Object?>{
      for (final MapEntry<SudokuVariant, int> entry in variantWins.entries)
        entry.key.code: entry.value,
    },
    'variantBestTimes': <String, Object?>{
      for (final MapEntry<SudokuVariant, Map<Difficulty, int>> entry
          in variantBestTimes.entries)
        entry.key.code: <String, Object?>{
          for (final MapEntry<Difficulty, int> best in entry.value.entries)
            best.key.code: best.value,
        },
    },
    'variantGames': <String, Object?>{
      for (final MapEntry<SudokuVariant, GameState> entry
          in variantGames.entries)
        entry.key.code: entry.value.toJson(),
    },
  };

  /// 宽松解析：缺失或非法的字段回退默认值，永不抛出。
  static AppData fromJson(
    Object? raw, {
    required AppLanguage fallbackLanguage,
  }) {
    final AppData defaults = AppData.initial(language: fallbackLanguage);
    if (raw is! Map) return defaults;

    ThemeMode parseThemeMode(Object? value) => switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    int parseBattleColor(Object? value, int fallback) {
      if (value is num && value.isFinite) {
        final int color = value.toInt();
        if (color >= 0 && color <= 0xFFFFFFFF) return color;
      }
      return fallback;
    }

    final Map<GridSize, int> wins = <GridSize, int>{
      for (final GridSize size in GridSize.all) size: 0,
    };
    final Object? rawWins = raw['wins'];
    if (rawWins is Map) {
      for (final GridSize size in GridSize.all) {
        final Object? value = rawWins[size.code];
        if (value is num && value.isFinite && value > 0) {
          wins[size] = value.floor();
        }
      }
    }

    final Map<GridSize, Map<Difficulty, int>> bestTimes =
        <GridSize, Map<Difficulty, int>>{};
    final Object? rawBest = raw['bestTimes'];
    if (rawBest is Map) {
      for (final GridSize size in GridSize.all) {
        final Object? rawMap = rawBest[size.code];
        if (rawMap is! Map) continue;
        final Map<Difficulty, int> parsed = <Difficulty, int>{};
        for (final Difficulty difficulty in Difficulty.all) {
          final Object? value = rawMap[difficulty.code];
          if (value is num && value.isFinite && value >= 0) {
            parsed[difficulty] = value.floor();
          }
        }
        if (parsed.isNotEmpty) bestTimes[size] = parsed;
      }
    }

    final List<RecentRecord> recent = <RecentRecord>[];
    final Object? rawRecent = raw['recent'];
    if (rawRecent is List) {
      for (final Object? item in rawRecent) {
        final RecentRecord? record = RecentRecord.fromJson(item);
        if (record != null) recent.add(record);
        if (recent.length >= kMaxRecentRecords) break;
      }
    }

    final Map<GridSize, GameState> games = <GridSize, GameState>{};
    final Object? rawGames = raw['games'];
    if (rawGames is Map) {
      for (final GridSize size in GridSize.all) {
        final GameState? state = normalizeState(rawGames[size.code]);
        if (state != null && state.size == size && !state.solved) {
          games[size] = state;
        }
      }
    }

    final Map<SudokuVariant, int> variantWins = <SudokuVariant, int>{};
    final Object? rawVariantWins = raw['variantWins'];
    if (rawVariantWins is Map) {
      for (final SudokuVariant variant in SudokuVariant.values) {
        final Object? value = rawVariantWins[variant.code];
        if (value is num && value.isFinite && value > 0) {
          variantWins[variant] = value.floor();
        }
      }
    }

    final Map<SudokuVariant, Map<Difficulty, int>> variantBestTimes =
        <SudokuVariant, Map<Difficulty, int>>{};
    final Object? rawVariantBest = raw['variantBestTimes'];
    if (rawVariantBest is Map) {
      for (final SudokuVariant variant in SudokuVariant.values) {
        final Object? rawMap = rawVariantBest[variant.code];
        if (rawMap is! Map) continue;
        final Map<Difficulty, int> parsed = <Difficulty, int>{};
        for (final Difficulty difficulty in Difficulty.all) {
          final Object? value = rawMap[difficulty.code];
          if (value is num && value.isFinite && value >= 0) {
            parsed[difficulty] = value.floor();
          }
        }
        if (parsed.isNotEmpty) variantBestTimes[variant] = parsed;
      }
    }

    final Map<SudokuVariant, GameState> variantGames =
        <SudokuVariant, GameState>{};
    final Object? rawVariantGames = raw['variantGames'];
    if (rawVariantGames is Map) {
      for (final SudokuVariant variant in SudokuVariant.values) {
        final GameState? state = normalizeState(rawVariantGames[variant.code]);
        if (state != null && state.variant == variant && !state.solved) {
          variantGames[variant] = state;
        }
      }
    }

    final AppData data = AppData(
      themeMode: parseThemeMode(raw['themeMode']),
      language:
          AppLanguage.fromCode(raw['language']?.toString()) ?? fallbackLanguage,
      defaultDifficulty:
          Difficulty.fromCode(raw['defaultDifficulty']?.toString()) ??
          kDefaultDifficulty,
      highlightSame: raw['highlightSame'] is bool
          ? raw['highlightSame'] as bool
          : true,
      highlightPeers: raw['highlightPeers'] is bool
          ? raw['highlightPeers'] as bool
          : true,
      battleColor1: parseBattleColor(raw['battleColor1'], kBattleColor1Default),
      battleColor2: parseBattleColor(raw['battleColor2'], kBattleColor2Default),
      welcomed: raw['welcomed'] == true,
      allGridsUnlocked: raw['allGridsUnlocked'] == true,
      wins: Map<GridSize, int>.unmodifiable(wins),
      bestTimes: Map<GridSize, Map<Difficulty, int>>.unmodifiable(
        bestTimes.map(
          (GridSize key, Map<Difficulty, int> value) =>
              MapEntry<GridSize, Map<Difficulty, int>>(
                key,
                Map<Difficulty, int>.unmodifiable(value),
              ),
        ),
      ),
      recent: List<RecentRecord>.unmodifiable(recent),
      games: Map<GridSize, GameState>.unmodifiable(games),
      variantWins: Map<SudokuVariant, int>.unmodifiable(variantWins),
      variantBestTimes: Map<SudokuVariant, Map<Difficulty, int>>.unmodifiable(
        variantBestTimes.map(
          (SudokuVariant key, Map<Difficulty, int> value) =>
              MapEntry<SudokuVariant, Map<Difficulty, int>>(
                key,
                Map<Difficulty, int>.unmodifiable(value),
              ),
        ),
      ),
      variantGames: Map<SudokuVariant, GameState>.unmodifiable(variantGames),
    );

    // 未解锁宫格上的旧存档 / 旧胜场不显示（保留数据但不可进入）。
    return data;
  }
}
