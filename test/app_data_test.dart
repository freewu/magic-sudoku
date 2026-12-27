import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/l10n/app_language.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';

import 'test_helpers.dart';

void main() {
  group('AppData 初始与解锁规则', () {
    test('初始状态', () {
      final AppData data = AppData.initial(language: AppLanguage.en);
      expect(data.themeMode, ThemeMode.system);
      expect(data.language, AppLanguage.en);
      expect(data.defaultDifficulty, Difficulty.easy);
      expect(data.highlightSame, isTrue);
      expect(data.highlightPeers, isTrue);
      expect(data.welcomed, isFalse);
      expect(data.winsOf(GridSize.four), 0);
      expect(data.winsOf(GridSize.six), 0);
      expect(data.winsOf(GridSize.nine), 0);
      expect(data.isUnlocked(GridSize.four), isTrue);
      expect(data.isUnlocked(GridSize.six), isFalse);
      expect(data.isUnlocked(GridSize.nine), isFalse);
      expect(data.remainingToNext(GridSize.four), kUnlockWins);
      expect(data.remainingToNext(GridSize.nine), 0);
      expect(data.totalWins, 0);
      expect(data.bestTime(GridSize.four, Difficulty.easy), isNull);
      expect(data.overallBest(GridSize.four), isNull);
      expect(data.savedGame(GridSize.four), isNull);
      expect(data.recent, isEmpty);
      expect(
        data.bestTimesOf(GridSize.four).values.every((int? v) => v == null),
        isTrue,
      );
    });

    test('完成 4×4 五局解锁 6×6，再五局解锁 9×9', () {
      AppData data = AppData.initial();
      for (int i = 0; i < kUnlockWins; i++) {
        final WinResult result = data.recordWin(
          size: GridSize.four,
          difficulty: Difficulty.easy,
          seconds: 60 + i,
          at: DateTime(2025, 1, 1, 12, 0, i),
        );
        data = result.data;
        expect(data.winsOf(GridSize.four), i + 1);
        if (i < kUnlockWins - 1) {
          expect(result.newlyUnlocked, isNull);
          expect(data.isUnlocked(GridSize.six), isFalse);
          expect(data.remainingToNext(GridSize.four), kUnlockWins - (i + 1));
        } else {
          expect(result.newlyUnlocked, GridSize.six);
          expect(data.isUnlocked(GridSize.six), isTrue);
          expect(data.remainingToNext(GridSize.four), 0);
        }
        expect(data.isUnlocked(GridSize.nine), isFalse);
      }

      for (int i = 0; i < kUnlockWins; i++) {
        final WinResult result = data.recordWin(
          size: GridSize.six,
          difficulty: Difficulty.medium,
          seconds: 120 - i,
        );
        data = result.data;
        if (i == kUnlockWins - 1) {
          expect(result.newlyUnlocked, GridSize.nine);
          expect(data.isUnlocked(GridSize.nine), isTrue);
        } else {
          expect(result.newlyUnlocked, isNull);
          expect(data.isUnlocked(GridSize.nine), isFalse);
        }
      }

      final WinResult nine = data.recordWin(
        size: GridSize.nine,
        difficulty: Difficulty.easy,
        seconds: 200,
      );
      expect(nine.newlyUnlocked, isNull);
      expect(nine.data.winsOf(GridSize.nine), 1);
      expect(nine.data.totalWins, kUnlockWins * 2 + 1);
    });

    test('allGridsUnlocked 解除全部宫格限制并支持读写与重置保留', () {
      final AppData data = AppData.initial().copyWith(allGridsUnlocked: true);
      expect(data.isUnlocked(GridSize.four), isTrue);
      expect(data.isUnlocked(GridSize.six), isTrue);
      expect(data.isUnlocked(GridSize.nine), isTrue);
      expect(data.remainingToNext(GridSize.four), 0);
      expect(data.remainingToNext(GridSize.six), 0);
      expect(data.savedGame(GridSize.six), isNull);
      final GameState state6 = createState(
        generatePuzzle(Difficulty.easy, size: GridSize.six, seed: 3),
      );
      expect(
        data.withGame(GridSize.six, state6).savedGame(GridSize.six),
        isNotNull,
      );

      final AppData restored = AppData.fromJson(
        data.toJson(),
        fallbackLanguage: AppLanguage.en,
      );
      expect(restored.allGridsUnlocked, isTrue);
      expect(restored.isUnlocked(GridSize.nine), isTrue);
      expect(restored.resetProgress().allGridsUnlocked, isTrue);
      expect(
        AppData.fromJson(
          const <String, Object?>{},
          fallbackLanguage: AppLanguage.en,
        ).allGridsUnlocked,
        isFalse,
      );
    });

    test('recordWin 更新最佳用时、最近记录并清除存档', () {
      final GameState saved = sampleState();
      AppData data = AppData.initial().withGame(GridSize.four, saved);
      expect(data.savedGame(GridSize.four), isNotNull);

      final DateTime t0 = DateTime(2025, 3, 1, 10, 0, 0);
      WinResult first = data.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.easy,
        seconds: 80,
        at: t0,
      );
      data = first.data;
      expect(first.isNewBest, isTrue);
      expect(data.bestTime(GridSize.four, Difficulty.easy), 80);
      expect(data.bestTime(GridSize.four, Difficulty.hard), isNull);
      expect(data.overallBest(GridSize.four), 80);
      expect(data.savedGame(GridSize.four), isNull);
      expect(data.recent.length, 1);
      expect(data.recent.first.seconds, 80);
      expect(data.recent.first.size, GridSize.four);
      expect(data.recent.first.difficulty, Difficulty.easy);
      expect(data.recent.first.at, t0.millisecondsSinceEpoch);
      expect(data.recent.first.dateTime, t0);

      // 更慢：不刷新纪录，记录追加在最前
      final WinResult slower = data.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.easy,
        seconds: 120,
        at: t0.add(const Duration(minutes: 1)),
      );
      data = slower.data;
      expect(slower.isNewBest, isFalse);
      expect(data.bestTime(GridSize.four, Difficulty.easy), 80);
      expect(data.recent.first.seconds, 120);
      expect(data.recent.last.seconds, 80);

      // 更快：刷新纪录
      final WinResult faster = data.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.easy,
        seconds: 45,
      );
      data = faster.data;
      expect(faster.isNewBest, isTrue);
      expect(data.bestTime(GridSize.four, Difficulty.easy), 45);
      expect(data.overallBest(GridSize.four), 45);
      expect(data.winsOf(GridSize.four), 3);

      // 其他难度独立记录；负数用时按 0
      final WinResult hard = data.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.hard,
        seconds: -10,
      );
      data = hard.data;
      expect(hard.isNewBest, isTrue);
      expect(data.bestTime(GridSize.four, Difficulty.hard), 0);
      expect(data.bestTime(GridSize.four, Difficulty.easy), 45);
      expect(data.overallBest(GridSize.four), 0);
      expect(data.recent.length, 4);
    });

    test('最近记录最多保留 kMaxRecentRecords 条', () {
      AppData data = AppData.initial();
      for (int i = 0; i < kMaxRecentRecords + 5; i++) {
        data = data
            .recordWin(
              size: GridSize.four,
              difficulty: Difficulty.easy,
              seconds: i,
            )
            .data;
      }
      expect(data.recent.length, kMaxRecentRecords);
      expect(data.recent.first.seconds, kMaxRecentRecords + 4);
      expect(data.winsOf(GridSize.four), kMaxRecentRecords + 5);
      expect(data.bestTime(GridSize.four, Difficulty.easy), 0);
    });

    test('savedGame 只返回已解锁宫格的存档', () {
      final Puzzle puzzle6 = generatePuzzle(
        Difficulty.easy,
        size: GridSize.six,
        seed: 9,
      );
      final GameState state6 = createState(puzzle6);
      final AppData locked = AppData.initial().withGame(GridSize.six, state6);
      expect(locked.savedGame(GridSize.six), isNull);
      final AppData unlocked = locked.copyWith(
        wins: <GridSize, int>{GridSize.four: kUnlockWins},
      );
      expect(unlocked.savedGame(GridSize.six), isNotNull);
      expect(unlocked.savedGame(GridSize.six)!.size, GridSize.six);
    });

    test('withGame 忽略已解开的对局', () {
      final GameState solved = sampleState(board: nearCompletePuzzle4)
          .copyWith(grid: cloneGrid(sampleSolution4), solved: true);
      final AppData data = AppData.initial().withGame(GridSize.four, solved);
      expect(data.games, isEmpty);
    });

    test('clearBestTimes 只清纪录不影响进度与设置', () {
      final AppData base = AppData.initial(language: AppLanguage.ja).copyWith(
        themeMode: ThemeMode.dark,
        defaultDifficulty: Difficulty.hard,
        highlightSame: false,
        highlightPeers: false,
        welcomed: true,
        wins: <GridSize, int>{GridSize.four: kUnlockWins},
        bestTimes: <GridSize, Map<Difficulty, int>>{
          GridSize.four: <Difficulty, int>{Difficulty.easy: 30},
        },
        recent: <RecentRecord>[
          RecentRecord(
            size: GridSize.four,
            difficulty: Difficulty.easy,
            seconds: 30,
            at: 1000,
          ),
        ],
        games: <GridSize, GameState>{GridSize.four: sampleState()},
      );
      final AppData cleared = base.clearBestTimes();
      expect(cleared.bestTimes, isEmpty);
      expect(cleared.recent, isEmpty);
      expect(cleared.winsOf(GridSize.four), kUnlockWins);
      expect(cleared.games, contains(GridSize.four));
      expect(cleared.themeMode, ThemeMode.dark);
      expect(cleared.language, AppLanguage.ja);
      expect(cleared.defaultDifficulty, Difficulty.hard);
      expect(cleared.highlightSame, isFalse);
      expect(cleared.highlightPeers, isFalse);
      expect(cleared.welcomed, isTrue);
    });

    test('resetProgress 清进度并保留设置', () {
      final AppData base = AppData.initial(language: AppLanguage.es).copyWith(
        themeMode: ThemeMode.light,
        defaultDifficulty: Difficulty.expert,
        highlightSame: false,
        highlightPeers: false,
        welcomed: false,
        wins: <GridSize, int>{GridSize.four: 7, GridSize.six: 3},
        bestTimes: <GridSize, Map<Difficulty, int>>{
          GridSize.four: <Difficulty, int>{Difficulty.easy: 30},
        },
        recent: <RecentRecord>[
          RecentRecord(
            size: GridSize.four,
            difficulty: Difficulty.easy,
            seconds: 30,
            at: 1000,
          ),
        ],
        games: <GridSize, GameState>{GridSize.four: sampleState()},
      );
      final AppData reset = base.resetProgress();
      expect(reset.winsOf(GridSize.four), 0);
      expect(reset.winsOf(GridSize.six), 0);
      expect(reset.bestTimes, isEmpty);
      expect(reset.recent, isEmpty);
      expect(reset.games, isEmpty);
      expect(reset.isUnlocked(GridSize.six), isFalse);
      expect(reset.themeMode, ThemeMode.light);
      expect(reset.language, AppLanguage.es);
      expect(reset.defaultDifficulty, Difficulty.expert);
      expect(reset.highlightSame, isFalse);
      expect(reset.highlightPeers, isFalse);
      expect(reset.welcomed, isTrue);
    });
  });

  group('序列化', () {
    test('toJson / fromJson 往返', () {
      final GameState state = fillCell(sampleState(), 0, 1, 2);
      final AppData data = AppData.initial(language: AppLanguage.zhHant)
          .copyWith(
            themeMode: ThemeMode.dark,
            defaultDifficulty: Difficulty.medium,
            highlightSame: false,
            highlightPeers: false,
            welcomed: true,
            wins: <GridSize, int>{GridSize.four: 5, GridSize.six: 2},
            bestTimes: <GridSize, Map<Difficulty, int>>{
              GridSize.four: <Difficulty, int>{
                Difficulty.easy: 42,
                Difficulty.hard: 77,
              },
            },
            recent: <RecentRecord>[
              RecentRecord(
                size: GridSize.four,
                difficulty: Difficulty.easy,
                seconds: 42,
                at: DateTime(2025, 5, 1).millisecondsSinceEpoch,
              ),
              RecentRecord(
                size: GridSize.six,
                difficulty: Difficulty.medium,
                seconds: 123,
                at: DateTime(2025, 5, 2).millisecondsSinceEpoch,
              ),
            ],
            games: <GridSize, GameState>{GridSize.four: state},
          );

      final Map<String, Object?> json = data.toJson();
      expect(json['version'], 1);
      final Object? decoded = jsonDecode(jsonEncode(json));
      final AppData restored = AppData.fromJson(
        decoded,
        fallbackLanguage: AppLanguage.en,
      );

      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.language, AppLanguage.zhHant);
      expect(restored.defaultDifficulty, Difficulty.medium);
      expect(restored.highlightSame, isFalse);
      expect(restored.highlightPeers, isFalse);
      expect(restored.welcomed, isTrue);
      expect(restored.winsOf(GridSize.four), 5);
      expect(restored.winsOf(GridSize.six), 2);
      expect(restored.winsOf(GridSize.nine), 0);
      expect(restored.bestTime(GridSize.four, Difficulty.easy), 42);
      expect(restored.bestTime(GridSize.four, Difficulty.hard), 77);
      expect(restored.bestTime(GridSize.four, Difficulty.expert), isNull);
      expect(restored.bestTime(GridSize.six, Difficulty.easy), isNull);
      expect(restored.recent.length, 2);
      expect(restored.recent.first.seconds, 42);
      expect(restored.recent.first.size, GridSize.four);
      expect(
        restored.recent.first.at,
        DateTime(2025, 5, 1).millisecondsSinceEpoch,
      );
      expect(restored.recent.last.size, GridSize.six);
      expect(restored.recent.last.difficulty, Difficulty.medium);
      expect(restored.recent.last.seconds, 123);
      final GameState? restoredGame = restored.savedGame(GridSize.four);
      expect(restoredGame, isNotNull);
      expect(restoredGame!.grid, state.grid);
      expect(restoredGame.puzzle, state.puzzle);
      expect(restoredGame.solution, state.solution);
      expect(restoredGame.notes, state.notes);
      expect(restoredGame.elapsed, state.elapsed);
      expect(restoredGame.solved, isFalse);
    });

    test('fromJson 对非法 / 缺失字段宽松回退', () {
      final AppData defaults = AppData.fromJson(
        null,
        fallbackLanguage: AppLanguage.ja,
      );
      expect(defaults.language, AppLanguage.ja);
      expect(defaults.themeMode, ThemeMode.system);
      expect(defaults.winsOf(GridSize.four), 0);
      expect(defaults.welcomed, isFalse);

      final AppData malformed = AppData.fromJson(<String, Object?>{
        'themeMode': 'neon',
        'language': 'klingon',
        'defaultDifficulty': 'insane',
        'highlightSame': 'yes',
        'highlightPeers': false,
        'welcomed': 'true',
        'wins': <String, Object?>{'4': -3, '6': 'five', '9': 2.9},
        'bestTimes': <String, Object?>{
          '4': <String, Object?>{'easy': -5, 'medium': 33.8, 'hard': 'slow'},
          '6': 'oops',
        },
        'recent': <Object?>[
          null,
          <String, Object?>{'size': 99, 'difficulty': 'easy', 'seconds': 1},
          <String, Object?>{
            'size': 4,
            'difficulty': 'easy',
            'seconds': 18.7,
            'at': 1234,
          },
          <String, Object?>{'size': '6', 'difficulty': 'medium', 'seconds': -1},
        ],
        'games': <String, Object?>{
          '4': 'broken',
          '6': <String, Object?>{'size': 6, 'puzzle': samplePuzzle4},
        },
      }, fallbackLanguage: AppLanguage.en);
      expect(malformed.themeMode, ThemeMode.system);
      expect(malformed.language, AppLanguage.en);
      expect(malformed.defaultDifficulty, Difficulty.easy);
      expect(malformed.highlightSame, isTrue);
      expect(malformed.highlightPeers, isFalse);
      expect(malformed.welcomed, isFalse);
      expect(malformed.winsOf(GridSize.four), 0);
      expect(malformed.winsOf(GridSize.six), 0);
      expect(malformed.winsOf(GridSize.nine), 2);
      expect(malformed.bestTime(GridSize.four, Difficulty.easy), isNull);
      expect(malformed.bestTime(GridSize.four, Difficulty.medium), 33);
      expect(malformed.bestTime(GridSize.four, Difficulty.hard), isNull);
      expect(malformed.bestTime(GridSize.six, Difficulty.easy), isNull);
      // 非法项（缺字段 / 方向未知 / 负数秒）均被跳过
      expect(malformed.recent.length, 1);
      expect(malformed.recent.first.size, GridSize.four);
      expect(malformed.recent.first.seconds, 18);
      expect(malformed.recent.first.at, 1234);
      // 尺寸不匹配的存档被丢弃
      expect(malformed.games, isEmpty);
    });

    test('RecentRecord.fromJson 校验字段', () {
      expect(RecentRecord.fromJson(null), isNull);
      expect(RecentRecord.fromJson(<String, Object?>{}), isNull);
      expect(
        RecentRecord.fromJson(<String, Object?>{
          'size': 4,
          'difficulty': 'easy',
          'seconds': -1,
        }),
        isNull,
      );
      expect(
        RecentRecord.fromJson(<String, Object?>{
          'size': 4,
          'difficulty': 'unknown',
          'seconds': 10,
        }),
        isNull,
      );
      final RecentRecord? record = RecentRecord.fromJson(<String, Object?>{
        'size': '9',
        'difficulty': 'expert',
        'seconds': 305.9,
        'at': 42,
      });
      expect(record, isNotNull);
      expect(record!.size, GridSize.nine);
      expect(record.difficulty, Difficulty.expert);
      expect(record.seconds, 305);
      expect(record.at, 42);
      expect(record.toJson()['difficulty'], 'expert');
      final Map<String, Object?> map = record.toJson();
      expect(map['size'], 9);
      expect(map['seconds'], 305);
      expect(map['at'], 42);
    });
  });
}
