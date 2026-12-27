import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/l10n/app_language.dart';
import 'package:magic_sudoku/services/settings_store.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/state/game_controller.dart';
import 'package:magic_sudoku/state/settings_controller.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';

import 'test_helpers.dart';

class _ThrowingStore implements SettingsStore {
  @override
  Future<String?> read() async => throw const FileSystemException('boom');

  @override
  Future<void> write(String contents) async =>
      throw const FileSystemException('boom');

  @override
  Future<void> clear() async => throw const FileSystemException('boom');
}

void main() {
  group('FileSettingsStore', () {
    late Directory temp;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('magic_sudoku_store_');
    });

    tearDown(() async {
      if (await temp.exists()) await temp.delete(recursive: true);
    });

    test('读写 / 清空 JSON 文件', () async {
      final String nested = '${temp.path}${Platform.pathSeparator}sub';
      final FileSettingsStore store = FileSettingsStore(directory: nested);
      expect(await store.read(), isNull);

      await store.write('{"hello":"world"}');
      final File file = File('$nested${Platform.pathSeparator}settings.json');
      expect(await file.exists(), isTrue);
      expect(await store.read(), '{"hello":"world"}');

      await store.write('{"hello":"again"}');
      expect(await store.read(), '{"hello":"again"}');

      await store.clear();
      expect(await store.read(), isNull);
      // 再次清空不报错
      await store.clear();
    });

    test('目录不可用时不抛异常', () async {
      final File blocker = File('${temp.path}${Platform.pathSeparator}blocker');
      await blocker.writeAsString('not a directory');
      final FileSettingsStore store = FileSettingsStore(
        directory: '${blocker.path}${Platform.pathSeparator}sub',
      );
      await store.write('data');
      expect(await store.read(), isNull);
      await store.clear();
      expect(
        FileSettingsStore.encode(<String, Object?>{'a': 1}),
        contains('"a"'),
      );
    });

    test('平台默认目录非空', () {
      expect(FileSettingsStore.defaultDirectory(), isNotNull);
    });
  });

  group('SettingsController', () {
    test('load 读取正常存档', () async {
      final AppData saved = AppData.initial(language: AppLanguage.ja).copyWith(
        themeMode: ThemeMode.dark,
        defaultDifficulty: Difficulty.hard,
        highlightSame: false,
        highlightPeers: false,
        welcomed: true,
        wins: <GridSize, int>{GridSize.four: 3},
        bestTimes: <GridSize, Map<Difficulty, int>>{
          GridSize.four: <Difficulty, int>{Difficulty.hard: 99},
        },
        games: <GridSize, GameState>{GridSize.four: sampleState()},
      );
      final MemoryStore store = MemoryStore(jsonEncode(saved.toJson()));
      final SettingsController controller = await SettingsController.load(
        store: store,
        systemLanguage: AppLanguage.en,
      );
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.language, AppLanguage.ja);
      expect(controller.defaultDifficulty, Difficulty.hard);
      expect(controller.highlightSame, isFalse);
      expect(controller.highlightPeers, isFalse);
      expect(controller.welcomed, isTrue);
      expect(controller.winsOf(GridSize.four), 3);
      expect(controller.isUnlocked(GridSize.six), isFalse);
      expect(controller.bestTime(GridSize.four, Difficulty.hard), 99);
      expect(controller.overallBest(GridSize.four), 99);
      expect(controller.savedGame(GridSize.four), isNotNull);
      expect(controller.store, same(store));
    });

    test('load 空文件 / 损坏 JSON / 读取异常均回退默认语言', () async {
      for (final String? contents in <String?>[null, '', '   ', '{oops']) {
        final SettingsController controller = await SettingsController.load(
          store: MemoryStore(contents),
          systemLanguage: AppLanguage.es,
        );
        expect(controller.language, AppLanguage.es, reason: '$contents');
        expect(controller.themeMode, ThemeMode.system);
        expect(controller.winsOf(GridSize.four), 0);
        expect(controller.welcomed, isFalse);
      }
      final SettingsStore throwing = _ThrowingStore();
      final SettingsController controller = await SettingsController.load(
        store: throwing,
        systemLanguage: AppLanguage.zhHant,
      );
      expect(controller.language, AppLanguage.zhHant);
    });

    test('无 store 时仅内存更新', () async {
      final SettingsController controller = SettingsController(
        initialData: AppData.initial(),
      );
      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);
      await controller.markWelcomed();
      expect(controller.welcomed, isTrue);
    });

    test('设置项修改会通知并持久化，相同值不重复写', () async {
      final MemoryStore store = MemoryStore();
      final SettingsController controller = SettingsController(
        initialData: AppData.initial(language: AppLanguage.en),
        store: store,
      );
      int notifications = 0;
      controller.addListener(() => notifications++);

      await controller.setThemeMode(ThemeMode.light);
      expect(controller.themeMode, ThemeMode.light);
      expect(notifications, 1);
      expect(store.writes, 1);
      await controller.setThemeMode(ThemeMode.light);
      expect(store.writes, 1);
      expect(notifications, 1);

      await controller.setLanguage(AppLanguage.ja);
      expect(controller.language, AppLanguage.ja);
      await controller.setDefaultDifficulty(Difficulty.expert);
      expect(controller.defaultDifficulty, Difficulty.expert);
      await controller.setHighlightSame(false);
      expect(controller.highlightSame, isFalse);
      await controller.setHighlightPeers(false);
      expect(controller.highlightPeers, isFalse);
      await controller.markWelcomed();
      expect(controller.welcomed, isTrue);
      await controller.markWelcomed();
      expect(notifications, 6);
      expect(store.writes, 6);

      final Map<String, Object?> decoded =
          jsonDecode(store.contents!) as Map<String, Object?>;
      expect(decoded['themeMode'], 'light');
      expect(decoded['language'], 'ja');
      expect(decoded['defaultDifficulty'], 'expert');
      expect(decoded['highlightSame'], false);
      expect(decoded['highlightPeers'], false);
      expect(decoded['welcomed'], true);
    });

    test('saveGame / clearGame 与存档过滤', () async {
      final MemoryStore store = MemoryStore();
      final SettingsController controller = SettingsController(
        initialData: AppData.initial(),
        store: store,
      );
      final GameState state = fillCell(sampleState(), 0, 1, 2);
      await controller.saveGame(state);
      expect(controller.savedGame(GridSize.four), isNotNull);
      expect(controller.savedGame(GridSize.four)!.grid[0][1], 2);
      expect(store.writes, 1);
      // null 直接忽略
      await controller.saveGame(null);
      expect(store.writes, 1);
      await controller.clearGame(GridSize.four);
      expect(controller.savedGame(GridSize.four), isNull);
      expect(store.writes, 2);
      // 无存档时清除不写
      await controller.clearGame(GridSize.four);
      expect(store.writes, 2);
      // 已解开的状态不会保存
      final GameState solved = state.copyWith(
        grid: cloneGrid(sampleSolution4),
        solved: true,
      );
      await controller.saveGame(solved);
      expect(controller.savedGame(GridSize.four), isNull);
      expect(store.writes, 2);
    });

    test('recordWin 返回解锁结果并落盘', () async {
      final MemoryStore store = MemoryStore();
      final SettingsController controller = SettingsController(
        initialData: AppData.initial().copyWith(
          wins: <GridSize, int>{GridSize.four: kUnlockWins - 1},
        ),
        store: store,
      );
      final WinResult result = await controller.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.medium,
        seconds: 88,
      );
      expect(result.isNewBest, isTrue);
      expect(result.newlyUnlocked, GridSize.six);
      expect(result.data.winsOf(GridSize.four), kUnlockWins);
      expect(controller.isUnlocked(GridSize.six), isTrue);
      expect(controller.winsOf(GridSize.four), kUnlockWins);
      expect(controller.bestTime(GridSize.four, Difficulty.medium), 88);
      expect(store.writes, 1);
      final AppData reloaded = AppData.fromJson(
        jsonDecode(store.contents!),
        fallbackLanguage: AppLanguage.en,
      );
      expect(reloaded.winsOf(GridSize.four), kUnlockWins);
      expect(reloaded.isUnlocked(GridSize.six), isTrue);
    });

    test('clearBestTimes / resetProgress 落盘并保留设置', () async {
      final MemoryStore store = MemoryStore();
      final AppData initial = AppData.initial(language: AppLanguage.zhHant)
          .copyWith(
            themeMode: ThemeMode.dark,
            defaultDifficulty: Difficulty.hard,
            highlightSame: false,
            welcomed: true,
            wins: <GridSize, int>{GridSize.four: kUnlockWins},
            bestTimes: <GridSize, Map<Difficulty, int>>{
              GridSize.four: <Difficulty, int>{Difficulty.easy: 12},
            },
            recent: <RecentRecord>[
              RecentRecord(
                size: GridSize.four,
                difficulty: Difficulty.easy,
                seconds: 12,
                at: 999,
              ),
            ],
            games: <GridSize, GameState>{GridSize.four: sampleState()},
          );
      final SettingsController controller = SettingsController(
        initialData: initial,
        store: store,
      );
      await controller.clearBestTimes();
      expect(controller.bestTime(GridSize.four, Difficulty.easy), isNull);
      expect(controller.data.recent, isEmpty);
      expect(controller.winsOf(GridSize.four), kUnlockWins);
      expect(controller.savedGame(GridSize.four), isNotNull);

      await controller.resetProgress();
      expect(controller.winsOf(GridSize.four), 0);
      expect(controller.isUnlocked(GridSize.six), isFalse);
      expect(controller.bestTime(GridSize.four, Difficulty.easy), isNull);
      expect(controller.savedGame(GridSize.four), isNull);
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.language, AppLanguage.zhHant);
      expect(controller.defaultDifficulty, Difficulty.hard);
      expect(controller.highlightSame, isFalse);
      expect(controller.welcomed, isTrue);
    });

    test('写入失败不影响状态更新', () async {
      final SettingsController controller = SettingsController(
        initialData: AppData.initial(),
        store: _ThrowingStore(),
      );
      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);
      await controller.recordWin(
        size: GridSize.four,
        difficulty: Difficulty.easy,
        seconds: 10,
      );
      expect(controller.winsOf(GridSize.four), 1);
    });
  });

  group('GameController', () {
    late SettingsController settings;

    setUp(() {
      settings = SettingsController(
        initialData: AppData.initial().copyWith(welcomed: true),
      );
    });

    test('开局状态与输入 / 候选 / 擦除 / 存档', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      expect(game.size, GridSize.four);
      expect(game.difficulty, Difficulty.easy);
      expect(game.elapsed, 0);
      expect(game.solved, isFalse);
      expect(game.canUndo, isFalse);
      expect(game.winResult, isNull);
      expect(game.lastHintCell, isNull);
      expect(game.highlightSame, isTrue);
      expect(game.highlightPeers, isTrue);

      // 题面格不能输入
      await game.enterDigit(0, 0, 2);
      expect(game.state.grid[0][0], 1);
      expect(game.canUndo, isFalse);

      await game.enterDigit(0, 1, 2);
      expect(game.state.grid[0][1], 2);
      expect(game.canUndo, isTrue);
      expect(settings.savedGame(GridSize.four)!.grid[0][1], 2);

      // 候选模式
      game.inputNote(0, 2, 3);
      game.inputNote(0, 2, 1);
      expect(noteValues(game.state.notes[0][2], GridSize.four), <int>[1, 3]);
      expect(
        settings.savedGame(GridSize.four)!.notes[0][2],
        game.state.notes[0][2],
      );
      game.inputNote(0, 2, 1);
      expect(noteValues(game.state.notes[0][2], GridSize.four), <int>[3]);

      // 擦除已有数字
      game.erase(0, 1);
      expect(game.state.grid[0][1], 0);
      // 无数字时擦除清空本格候选
      game.erase(0, 2);
      expect(game.state.notes[0][2], 0);
      // 题面格忽略
      game.erase(0, 0);
      expect(game.state.grid[0][0], 1);
    });

    test('候选不可写入已有数字格', () {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      game.inputNote(0, 0, 2);
      expect(game.state.notes[0][0], 0);
      game.inputNote(0, 1, 2);
      game.inputNote(0, 1, 3);
      game.enterDigit(0, 1, 2);
      // 填写会清掉本格候选
      expect(game.state.notes[0][1], 0);
      expect(game.state.grid[0][1], 2);
    });

    test('undo 恢复上一步并保留计时', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      expect(game.undo(), isFalse);
      await game.enterDigit(0, 1, 2);
      game.inputNote(0, 2, 3);
      expect(game.undo(), isTrue);
      expect(game.state.notes[0][2], 0);
      expect(game.state.grid[0][1], 2);
      expect(game.undo(), isTrue);
      expect(game.state.grid[0][1], 0);
      expect(game.canUndo, isFalse);
      expect(game.undo(), isFalse);
      expect(settings.savedGame(GridSize.four)!.grid[0][1], 0);
    });

    test('撤销栈最多保存 kUndoLimit 步', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      for (int i = 0; i < kUndoLimit + 5; i++) {
        await game.enterDigit(0, 1, i.isEven ? 2 : 3);
      }
      int undone = 0;
      while (game.undo()) {
        undone++;
      }
      expect(undone, kUndoLimit);
      expect(game.canUndo, isFalse);
      // 回溯到第 5 步后的状态：i=4（偶数）填 2
      expect(game.state.grid[0][1], 2);
    });

    test('hint 填入正确数字并可完成对局', () async {
      final GameController game = GameController(
        settings: settings,
        initialState: sampleState(),
      );
      addTearDown(game.dispose);
      final bool ok = await game.hint(rng: SudokuRng(3));
      expect(ok, isTrue);
      final (int r, int c) = game.lastHintCell!;
      expect(game.state.grid[r][c], sampleSolution4[r][c]);
      expect(game.solved, isFalse);
      expect(game.winResult, isNull);

      // 换到只差一格的题面
      final GameController near = GameController(
        settings: settings,
        initialState: sampleState(board: nearCompletePuzzle4),
      );
      addTearDown(near.dispose);
      final bool finished = await near.hint(rng: SudokuRng(1));
      expect(finished, isTrue);
      expect(near.lastHintCell, (3, 2));
      expect(near.solved, isTrue);
      expect(near.winResult, isNotNull);
      expect(near.winResult!.isNewBest, isTrue);
      expect(settings.winsOf(GridSize.four), 1);
      expect(settings.savedGame(GridSize.four), isNull);
      // 已完成后不再提示 / 输入
      expect(await near.hint(), isFalse);
      await near.enterDigit(0, 1, 2);
      near.inputNote(0, 2, 1);
      near.erase(3, 2);
      expect(near.state.grid[3][2], 2);
      expect(near.state.notes[0][2], 0);
    });

    test('填完最后一格记录通关并清除存档', () async {
      final GameController game = GameController(
        settings: settings,
        initialState: sampleState(board: nearCompletePuzzle4),
      );
      addTearDown(game.dispose);
      await game.enterDigit(3, 2, 2);
      expect(game.solved, isTrue);
      expect(game.canUndo, isFalse);
      final WinResult? result = game.winResult;
      expect(result, isNotNull);
      expect(result!.isNewBest, isTrue);
      expect(result.newlyUnlocked, isNull);
      expect(result.data.winsOf(GridSize.four), 1);
      expect(
        result.data.bestTime(GridSize.four, Difficulty.easy),
        game.elapsed,
      );
      expect(settings.winsOf(GridSize.four), 1);
      expect(settings.savedGame(GridSize.four), isNull);
      expect(settings.data.recent.first.size, GridSize.four);
    });

    test('错误数字不会通关', () async {
      final GameController game = GameController(
        settings: settings,
        initialState: sampleState(board: nearCompletePuzzle4),
      );
      addTearDown(game.dispose);
      await game.enterDigit(3, 2, 3);
      expect(game.solved, isFalse);
      expect(game.winResult, isNull);
      expect(settings.winsOf(GridSize.four), 0);
    });

    test('setDifficulty 更新归属难度并保存', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      int notifications = 0;
      game.addListener(() => notifications++);
      game.setDifficulty(Difficulty.hard);
      expect(game.difficulty, Difficulty.hard);
      expect(game.state.grid, samplePuzzle4);
      expect(notifications, 1);
      expect(settings.savedGame(GridSize.four)!.difficulty, Difficulty.hard);
      game.setDifficulty(Difficulty.hard);
      expect(notifications, 1);
    });

    test('restart 重置状态并清空撤销栈', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      await game.enterDigit(0, 1, 2);
      game.inputNote(0, 2, 3);
      game.restart();
      expect(game.state.grid, samplePuzzle4);
      expect(
        game.state.notes.every((List<int> row) => row.every((int v) => v == 0)),
        isTrue,
      );
      expect(game.elapsed, 0);
      expect(game.canUndo, isFalse);
      expect(game.winResult, isNull);
      expect(game.lastHintCell, isNull);
      expect(settings.savedGame(GridSize.four)!.grid, samplePuzzle4);
    });

    test('discard 后 dispose 不保存当前进度', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      await game.enterDigit(0, 1, 2);
      expect(settings.savedGame(GridSize.four), isNotNull);
      game.discard();
      game.dispose();
      // 已有存档需由界面调用 clearGame 清除；discard 只阻止写回。
      expect(settings.savedGame(GridSize.four)!.grid[0][1], 2);
      await settings.clearGame(GridSize.four);
      expect(settings.savedGame(GridSize.four), isNull);
    });

    test('未 discard 的 dispose 会保存当前进度', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      await game.enterDigit(0, 1, 2);
      expect(settings.savedGame(GridSize.four), isNotNull);
      game.dispose();
      expect(settings.savedGame(GridSize.four)!.grid[0][1], 2);
    });

    test('每秒钟计时并保存', () async {
      final GameController game = GameController.newGame(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(game.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 1300));
      expect(game.elapsed, greaterThanOrEqualTo(1));
      expect(
        settings.savedGame(GridSize.four)!.elapsed,
        greaterThanOrEqualTo(1),
      );
    });
  });
}
