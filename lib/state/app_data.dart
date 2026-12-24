import 'package:flutter/material.dart';

import '../l10n/app_language.dart';
import '../sudoku/sudoku_data.dart';
import '../sudoku/sudoku_logic.dart';

/// 一条通关记录。
@immutable
class RecentRecord {
  const RecentRecord({
    required this.size,
    required this.difficulty,
    required this.seconds,
    required this.at,
  });

  final GridSize size;
  final Difficulty difficulty;
  final int seconds;

  /// 通关时间（毫秒时间戳）。
  final int at;

  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(at);

  Map<String, Object?> toJson() => <String, Object?>{
    'size': size.size,
    'difficulty': difficulty.code,
    'seconds': seconds,
    'at': at,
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
    final int timestamp = at is num && at.isFinite
        ? at.toInt()
        : DateTime.now().millisecondsSinceEpoch;
    return RecentRecord(
      size: size,
      difficulty: difficulty,
      seconds: seconds.floor(),
      at: timestamp,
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
    required this.wins,
    required this.bestTimes,
    required this.recent,
    required this.games,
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
      wins: <GridSize, int>{for (final GridSize size in GridSize.all) size: 0},
      bestTimes: const <GridSize, Map<Difficulty, int>>{},
      recent: const <RecentRecord>[],
      games: const <GridSize, GameState>{},
    );
  }

  final ThemeMode themeMode;
  final AppLanguage language;
  final Difficulty defaultDifficulty;
  final bool highlightSame;
  final bool highlightPeers;

  /// 是否已经看过首次进入的欢迎引导。
  final bool welcomed;

  /// 各宫格累计通关局数（用于解锁）。
  final Map<GridSize, int> wins;

  /// 各宫格各难度的最佳用时（秒）。
  final Map<GridSize, Map<Difficulty, int>> bestTimes;

  /// 最近通关记录（最新在前，最多 [kMaxRecentRecords] 条）。
  final List<RecentRecord> recent;

  /// 各宫格未完成的对局存档。
  final Map<GridSize, GameState> games;

  int winsOf(GridSize size) => wins[size] ?? 0;

  /// 是否已解锁：4×4 默认解锁；其余需在上一档完成 [kUnlockWins] 局。
  bool isUnlocked(GridSize size) {
    final GridSize? previous = size.previous;
    if (previous == null) return true;
    return winsOf(previous) >= kUnlockWins;
  }

  /// 解锁下一档还差几局（已解锁或没有下一档时为 0）。
  int remainingToNext(GridSize size) {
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

  int get totalWins =>
      wins.values.fold<int>(0, (int sum, int count) => sum + count);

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
    bool? welcomed,
    Map<GridSize, int>? wins,
    Map<GridSize, Map<Difficulty, int>>? bestTimes,
    List<RecentRecord>? recent,
    Map<GridSize, GameState>? games,
  }) {
    return AppData(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      defaultDifficulty: defaultDifficulty ?? this.defaultDifficulty,
      highlightSame: highlightSame ?? this.highlightSame,
      highlightPeers: highlightPeers ?? this.highlightPeers,
      welcomed: welcomed ?? this.welcomed,
      wins: wins ?? this.wins,
      bestTimes: bestTimes ?? this.bestTimes,
      recent: recent ?? this.recent,
      games: games ?? this.games,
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

  /// 清空最佳用时与最近通关记录，不影响解锁进度与对局存档。
  AppData clearBestTimes() {
    return copyWith(
      bestTimes: const <GridSize, Map<Difficulty, int>>{},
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
      welcomed: true,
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
    'welcomed': welcomed,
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
      welcomed: raw['welcomed'] == true,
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
    );

    // 未解锁宫格上的旧存档 / 旧胜场不显示（保留数据但不可进入）。
    return data;
  }
}
