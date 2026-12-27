import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/app.dart';
import 'package:magic_sudoku/core/app_info.dart';
import 'package:magic_sudoku/l10n/app_i18n.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/state/settings_controller.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';
import 'package:magic_sudoku/sudoku/variant_data.dart';
import 'package:magic_sudoku/theme/app_theme.dart';
import 'package:magic_sudoku/theme/battle_colors.dart';
import 'package:magic_sudoku/ui/battle_page.dart';
import 'package:magic_sudoku/ui/widgets/sudoku_board.dart';

import 'test_helpers.dart';

Future<void> pumpApp(
  WidgetTester tester,
  SettingsController controller, {
  Size size = const Size(1120, 900),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MagicSudokuApp(controller: controller));
  await tester.pumpAndSettle();
}

Future<void> disposeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

String textOf(WidgetTester tester, Key key) =>
    tester.widget<Text>(find.byKey(key)).data ?? '';

void main() {
  testWidgets('首次启动展示欢迎引导，关闭后不再出现', (WidgetTester tester) async {
    final MemoryStore store = MemoryStore();
    final SettingsController controller = testController(
      store: store,
      welcomed: false,
    );
    await pumpApp(tester, controller);

    expect(find.byKey(const Key('welcome-dialog')), findsOneWidget);
    expect(find.text(t.welcomeTitle), findsOneWidget);
    expect(find.text(t.welcomeStep1Title), findsOneWidget);
    expect(find.text(t.welcomeGetStarted), findsOneWidget);
    expect(controller.welcomed, isFalse);

    await tester.tap(find.byKey(const Key('welcome-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('welcome-dialog')), findsNothing);
    expect(controller.welcomed, isTrue);
    expect(store.contents, isNotNull);

    // 重新从存储加载，模拟再次启动：不再展示引导。
    await disposeApp(tester);
    final SettingsController reloaded = await SettingsController.load(
      store: store,
      systemLanguage: AppLanguage.zhHans,
    );
    expect(reloaded.welcomed, isTrue);
    await pumpApp(tester, reloaded);
    expect(find.byKey(const Key('welcome-dialog')), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('宽屏侧边导航切换四个页面', (WidgetTester tester) async {
    final SettingsController controller = testController();
    await pumpApp(tester, controller);
    expect(find.text(t.learnTitle), findsWidgets);
    expect(find.text(t.learnUnlockHint), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav-advanced')));
    await tester.pumpAndSettle();
    expect(find.text(t.advancedTitle), findsWidgets);
    expect(find.text(t.variantName(SudokuVariant.killer)), findsOneWidget);
    expect(find.byKey(const Key('variant-card-arrow')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-diagonal')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-jigsaw')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-thermo')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-anti_knight')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-anti_king')), findsOneWidget);
    expect(
      find.byKey(const Key('variant-card-non_consecutive')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('variant-card-kropki')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-vx')), findsOneWidget);
    expect(find.byKey(const Key('variant-card-mixed')), findsOneWidget);
    expect(
      find.byKey(const Key('variant-card-german_whisper')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('nav-ranking')));
    await tester.pumpAndSettle();
    expect(find.text(t.rankingTitle), findsWidgets);

    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    expect(find.text(t.settingsTitle), findsWidgets);

    await tester.tap(find.byKey(const Key('nav-learn')));
    await tester.pumpAndSettle();
    expect(find.text(t.learnTitle), findsWidgets);
    await disposeApp(tester);
  });

  testWidgets('窄屏使用底部导航且各页面无布局溢出', (WidgetTester tester) async {
    final SettingsController controller = testController();
    await pumpApp(tester, controller, size: const Size(400, 860));
    expect(find.text(t.learnTitle), findsWidgets);
    expect(find.byKey(const Key('nav-learn')), findsOneWidget);

    for (final String id in <String>[
      'advanced',
      'ranking',
      'settings',
      'learn',
    ]) {
      await tester.tap(find.byKey(Key('nav-$id')));
      await tester.pumpAndSettle();
    }
    expect(find.text(t.learnTitle), findsWidgets);
    await disposeApp(tester);
  });

  testWidgets('入门页：未解锁宫格点击提示剩余局数，存档显示继续', (WidgetTester tester) async {
    final SettingsController controller = testController(
      wins: <GridSize, int>{GridSize.four: kUnlockWins - 1},
      games: <GridSize, GameState>{GridSize.four: sampleState()},
    );
    await pumpApp(tester, controller);
    expect(find.text(t.inProgress), findsOneWidget);
    expect(find.text(t.continueLabel), findsOneWidget);

    // 6×6 仍未解锁：点击只弹提示，不进入对局。
    await tester.tap(find.byKey(const Key('grid-card-6')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(t.unlockRemaining(1, 6)),
      ),
      findsOneWidget,
    );
    expect(find.text(t.gameTitle(6)), findsNothing);

    // 4×4 已解锁：进入对局。
    await tester.tap(find.byKey(const Key('grid-card-4')));
    await tester.pumpAndSettle();
    expect(find.text(t.gameTitle(4)), findsOneWidget);
    expect(find.byType(SudokuBoard), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('入门页：未完成对局可继续或重新开始', (WidgetTester tester) async {
    final GameState played = fillCell(sampleState(), 0, 1, 2);
    final SettingsController controller = testController(
      games: <GridSize, GameState>{GridSize.four: played},
    );
    await pumpApp(tester, controller);
    expect(find.byKey(const Key('grid-continue-4')), findsOneWidget);
    expect(find.byKey(const Key('grid-restart-4')), findsOneWidget);
    expect(find.text(t.restartLabel), findsOneWidget);
    // “有未完成的对局”位于继续按钮下方。
    final double continueBottom = tester
        .getBottomLeft(find.byKey(const Key('grid-continue-4')))
        .dy;
    final double badgeTop = tester.getTopLeft(find.text(t.inProgress)).dy;
    expect(badgeTop, greaterThan(continueBottom));

    await tester.tap(find.byKey(const Key('grid-restart-4')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(find.text(t.gameTitle(4)), findsOneWidget);
    expect(controller.savedGame(GridSize.four)!.grid, samplePuzzle4);
    await disposeApp(tester);
  });

  testWidgets('侧边栏显示版本号并可三击打开口令框', (WidgetTester tester) async {
    final SettingsController controller = testController();
    await pumpApp(tester, controller);
    expect(find.text(t.appTitle), findsNothing);
    expect(find.text('4×4 · 6×6 · 9×9'), findsNothing);
    expect(textOf(tester, const Key('sidebar-version')), 'v$kAppVersion');
    final Finder trigger = find.byKey(const Key('sidebar-version-trigger'));
    await tester.tap(trigger);
    await tester.tap(trigger);
    await tester.tap(trigger);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unlock-code-dialog')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('unlock-code-input')), 'nope');
    await tester.tap(find.byKey(const Key('unlock-code-submit')));
    await tester.pumpAndSettle();
    expect(find.text(t.unlockCodeInvalid), findsOneWidget);
    expect(controller.allGridsUnlocked, isFalse);

    await tester.tap(find.byKey(const Key('unlock-code-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unlock-code-dialog')), findsNothing);
    expect(controller.battleDebugMode, isTrue);
    await disposeApp(tester);
  });

  testWidgets('三击版本号激活对战调试模式，桌面端可进入对战', (WidgetTester tester) async {
    await withPlatform(TargetPlatform.windows, () async {
      final SettingsController controller = testController();
      setLogicalSize(tester, const Size(1120, 900));
      await pumpApp(tester, controller, size: const Size(1120, 900));
      expect(find.byKey(const Key('grid-battle-4')), findsNothing);
      expect(find.byKey(const Key('grid-battle-6')), findsNothing);

      final Finder trigger = find.byKey(const Key('sidebar-version-trigger'));
      await tester.tap(trigger);
      await tester.tap(trigger);
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      expect(controller.battleDebugMode, isTrue);
      expect(find.byKey(const Key('unlock-code-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('unlock-code-cancel')));
      await tester.pumpAndSettle();
      expect(find.text(t.battleDebugEnabled), findsOneWidget);

      expect(find.byKey(const Key('grid-battle-4')), findsOneWidget);
      expect(find.byKey(const Key('grid-battle-6')), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav-advanced')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('variant-battle-killer')), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text(t.battleColorsTitle), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav-learn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grid-battle-4')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-setup-dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('battle-setup-start')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-pane-1')), findsOneWidget);
      expect(find.byKey(const Key('battle-pane-2')), findsOneWidget);
      await disposeApp(tester);
    });
  });

  testWidgets('对局页：填数 / 候选 / 擦除 / 撤销 / 提示 / 冲突 / 重开 / 新游戏', (
    WidgetTester tester,
  ) async {
    final SettingsController controller = testController(
      games: <GridSize, GameState>{GridSize.four: sampleState()},
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('grid-card-4')));
    await tester.pumpAndSettle();

    expect(find.text(t.gameTitle(4)), findsOneWidget);
    expect(textOf(tester, const Key('stat-empty')), '7');
    expect(textOf(tester, const Key('stat-best')), '--:--');
    expect(find.byKey(const Key('cell-0-1')), findsOneWidget);

    // 填数
    await tester.tap(find.byKey(const Key('cell-0-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-2')));
    await tester.pump();
    expect(textOf(tester, const Key('stat-empty')), '6');
    expect(controller.savedGame(GridSize.four)!.grid[0][1], 2);

    // 冲突高亮
    await tester.tap(find.byKey(const Key('cell-1-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-1')));
    await tester.pump();
    final SudokuBoard board = tester.widget<SudokuBoard>(
      find.byType(SudokuBoard),
    );
    expect(board.conflicts, contains(1 * 4 + 0));
    expect(board.conflicts, contains(0));
    expect(board.selected, (1, 0));

    // 撤销
    await tester.tap(find.byKey(const Key('game-action-undo')));
    await tester.pump();
    expect(controller.savedGame(GridSize.four)!.grid[1][0], 0);
    expect(find.text(t.undoDone), findsOneWidget);

    // 候选模式
    await tester.tap(find.byKey(const Key('game-action-notes')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cell-0-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-1')));
    await tester.pump();
    expect(
      noteValues(
        controller.savedGame(GridSize.four)!.notes[0][2],
        GridSize.four,
      ),
      <int>[1, 3],
    );
    // 再点一次取消候选 1
    await tester.tap(find.byKey(const Key('game-num-1')));
    await tester.pump();
    expect(
      noteValues(
        controller.savedGame(GridSize.four)!.notes[0][2],
        GridSize.four,
      ),
      <int>[3],
    );
    // 退出候选模式后擦除：清空候选
    await tester.tap(find.byKey(const Key('game-action-notes')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-action-erase')));
    await tester.pump();
    expect(controller.savedGame(GridSize.four)!.notes[0][2], 0);

    // 擦除已有数字
    await tester.tap(find.byKey(const Key('cell-0-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-action-erase')));
    await tester.pump();
    expect(controller.savedGame(GridSize.four)!.grid[0][1], 0);
    expect(textOf(tester, const Key('stat-empty')), '7');

    // 提示
    await tester.tap(find.byKey(const Key('game-action-hint')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(textOf(tester, const Key('stat-empty')), '6');
    // 找到被提示填入的正确数字
    final GameState hinted = controller.savedGame(GridSize.four)!;
    int correctHintCells = 0;
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 4; c++) {
        if (hinted.puzzle[r][c] == 0 &&
            hinted.grid[r][c] != 0 &&
            hinted.grid[r][c] == hinted.solution[r][c]) {
          correctHintCells++;
        }
      }
    }
    expect(correctHintCells, 1);

    // 重新开始：有进度先确认，取消保留，确认后恢复题面
    await tester.tap(find.byKey(const Key('game-action-restart')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(controller.savedGame(GridSize.four)!.grid, isNot(samplePuzzle4));

    await tester.tap(find.byKey(const Key('game-action-restart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    final GameState restarted = controller.savedGame(GridSize.four)!;
    expect(restarted.grid, samplePuzzle4);
    expect(
      restarted.notes.every((List<int> row) => row.every((int v) => v == 0)),
      isTrue,
    );
    expect(textOf(tester, const Key('stat-empty')), '7');

    // 新游戏：有进度需确认，确认后生成新题
    await tester.tap(find.byKey(const Key('cell-0-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-new')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsNothing);
    expect(find.byType(SudokuBoard), findsOneWidget);
    // 新题已生成：与旧题面不同（由随机种子生成，理论上可能相同，但提示数均合法）
    final SudokuBoard newBoard = tester.widget<SudokuBoard>(
      find.byType(SudokuBoard),
    );
    expect(newBoard.state.grid, newBoard.state.puzzle);
    expect(
      emptyCount(newBoard.state),
      lessThanOrEqualTo(4 * 4 - targetClues(GridSize.four, Difficulty.easy)),
    );

    // 返回入门页
    await tester.tap(find.byKey(const Key('game-back')));
    await tester.pumpAndSettle();
    expect(find.text(t.learnTitle), findsWidgets);
    await disposeApp(tester);
  });

  testWidgets('对局页：切换难度需确认，取消不修改', (WidgetTester tester) async {
    final SettingsController controller = testController(
      games: <GridSize, GameState>{
        GridSize.four: fillCell(sampleState(), 0, 1, 2),
      },
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('grid-card-4')));
    await tester.pumpAndSettle();

    final Finder hard = find.byKey(const Key('game-difficulty-hard'));
    await tester.ensureVisible(hard);
    await tester.pumpAndSettle();
    await tester.tap(hard);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    expect(find.text(t.confirmRestartTitle), findsOneWidget);

    // 取消：难度和当前进度都不修改。
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    GameState state = controller.savedGame(GridSize.four)!;
    expect(state.difficulty, Difficulty.easy);
    expect(state.grid[0][1], 2);

    // 确认：应用新难度并重新开始当前题目。
    await tester.tap(hard);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    state = controller.savedGame(GridSize.four)!;
    expect(state.difficulty, Difficulty.hard);
    expect(state.grid, samplePuzzle4);
    expect(state.elapsed, 0);
    await disposeApp(tester);
  });

  testWidgets('通关：弹窗显示新纪录与解锁提示，再来一局', (WidgetTester tester) async {
    final SettingsController controller = testController(
      wins: <GridSize, int>{GridSize.four: kUnlockWins - 1},
      games: <GridSize, GameState>{
        GridSize.four: sampleState(board: nearCompletePuzzle4),
      },
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('grid-card-4')));
    await tester.pumpAndSettle();
    expect(textOf(tester, const Key('stat-empty')), '1');

    await tester.tap(find.byKey(const Key('cell-3-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('win-dialog')), findsOneWidget);
    expect(find.text(t.solvedTitle), findsOneWidget);
    expect(find.text(t.solvedNewRecord), findsOneWidget);
    expect(find.text(t.solvedUnlock(6)), findsOneWidget);
    expect(controller.winsOf(GridSize.four), kUnlockWins);
    expect(controller.isUnlocked(GridSize.six), isTrue);
    expect(controller.bestTime(GridSize.four, Difficulty.easy), isNotNull);
    expect(controller.savedGame(GridSize.four), isNull);

    // 再来一局：关闭弹窗并生成新题
    await tester.tap(find.byKey(const Key('win-play-again')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('win-dialog')), findsNothing);
    expect(find.byType(SudokuBoard), findsOneWidget);
    expect(find.byKey(const Key('game-loading')), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('通关：返回入门后 6×6 卡片解锁', (WidgetTester tester) async {
    final SettingsController controller = testController(
      wins: <GridSize, int>{GridSize.four: kUnlockWins - 1},
      games: <GridSize, GameState>{
        GridSize.four: sampleState(board: nearCompletePuzzle4),
      },
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('grid-card-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cell-3-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('game-num-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('win-back')));
    await tester.pumpAndSettle();

    expect(find.text(t.learnTitle), findsWidgets);
    final Finder sixCard = find.byKey(const Key('grid-card-6'));
    expect(
      find.descendant(of: sixCard, matching: find.text(t.unlockedLabel)),
      findsOneWidget,
    );
    // 现在可以进入 6×6 对局
    await tester.tap(sixCard);
    await tester.pumpAndSettle();
    expect(find.text(t.gameTitle(6)), findsOneWidget);
    expect(find.byType(SudokuBoard), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('设置页：主题 / 语言 / 默认难度 / 高亮开关', (WidgetTester tester) async {
    final SettingsController controller = testController();
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    // 关于卡片不显示仓库信息和 Flutter 字样。
    expect(find.textContaining('github.com'), findsNothing);
    expect(find.textContaining('Flutter'), findsNothing);

    // 主题
    await tester.tap(find.byKey(const Key('settings-theme-light')));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.light);
    expect(AppColors.active.isDark, isFalse);
    await tester.tap(find.byKey(const Key('settings-theme-dark')));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);
    expect(AppColors.active.isDark, isTrue);

    // 语言：下拉选择
    final Finder languageSelect = find.byKey(
      const Key('settings-language-select'),
    );
    await tester.ensureVisible(languageSelect);
    await tester.pumpAndSettle();
    await tester.tap(languageSelect);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-language-en')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-language-en')));
    await tester.pumpAndSettle();
    expect(controller.language, AppLanguage.en);
    expect(find.text(t.settingsTitle), findsWidgets);
    expect(t.settingsTitle, 'Settings');
    await tester.tap(find.byKey(const Key('settings-language-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-language-zh-Hans')));
    await tester.pumpAndSettle();
    expect(controller.language, AppLanguage.zhHans);
    expect(find.text(t.settingsTitle), findsWidgets);

    // 默认难度
    await tester.tap(find.byKey(const Key('settings-difficulty-hard')));
    await tester.pumpAndSettle();
    expect(controller.defaultDifficulty, Difficulty.hard);

    // 高亮开关
    final Finder sameSwitch = find.byKey(const Key('settings-highlight-same'));
    await tester.ensureVisible(sameSwitch);
    await tester.pumpAndSettle();
    await tester.tap(sameSwitch);
    await tester.pump();
    expect(controller.highlightSame, isFalse);
    final Finder peersSwitch = find.byKey(
      const Key('settings-highlight-peers'),
    );
    await tester.ensureVisible(peersSwitch);
    await tester.pumpAndSettle();
    await tester.tap(peersSwitch);
    await tester.pump();
    expect(controller.highlightPeers, isFalse);
    await disposeApp(tester);
  });

  testWidgets('设置页：清空纪录与重置进度需确认', (WidgetTester tester) async {
    final SettingsController controller = SettingsController(
      initialData: AppData.initial().copyWith(
        themeMode: ThemeMode.dark,
        defaultDifficulty: Difficulty.hard,
        welcomed: true,
        wins: <GridSize, int>{GridSize.four: kUnlockWins, GridSize.six: 2},
        bestTimes: <GridSize, Map<Difficulty, int>>{
          GridSize.four: <Difficulty, int>{Difficulty.easy: 42},
        },
        recent: <RecentRecord>[
          RecentRecord(
            size: GridSize.four,
            difficulty: Difficulty.easy,
            seconds: 42,
            at: 1000,
          ),
        ],
        games: <GridSize, GameState>{GridSize.four: sampleState()},
      ),
      store: MemoryStore(),
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();

    // 清空最佳纪录
    final Finder clearButton = find.byKey(const Key('settings-clear-best'));
    await tester.ensureVisible(clearButton);
    await tester.pumpAndSettle();
    await tester.tap(clearButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(controller.bestTime(GridSize.four, Difficulty.easy), isNull);
    expect(controller.data.recent, isEmpty);
    expect(controller.winsOf(GridSize.four), kUnlockWins);
    expect(find.text(t.clearedBestToast), findsOneWidget);

    // 重置进度：先取消
    final Finder resetButton = find.byKey(const Key('settings-reset-progress'));
    await tester.ensureVisible(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(controller.winsOf(GridSize.four), kUnlockWins);

    // 再确认
    await tester.tap(resetButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(controller.winsOf(GridSize.four), 0);
    expect(controller.winsOf(GridSize.six), 0);
    expect(controller.isUnlocked(GridSize.six), isFalse);
    expect(controller.savedGame(GridSize.four), isNull);
    expect(controller.themeMode, ThemeMode.dark);
    expect(controller.defaultDifficulty, Difficulty.hard);
    expect(find.text(t.resetProgressToast), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('高阶页：未完成变体对局可继续或重新开始', (WidgetTester tester) async {
    final GameState saved = sampleVariantState().copyWith(elapsed: 42);
    final SettingsController controller = testController(
      variantGames: <SudokuVariant, GameState>{SudokuVariant.killer: saved},
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-advanced')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('variant-continue-killer')), findsOneWidget);
    expect(find.byKey(const Key('variant-restart-killer')), findsOneWidget);
    expect(find.text(t.restartLabel), findsOneWidget);

    await tester.tap(find.byKey(const Key('variant-restart-killer')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(find.byType(SudokuBoard), findsOneWidget);
    final GameState restarted = controller.savedVariantGame(
      SudokuVariant.killer,
    )!;
    expect(restarted.elapsed, 0);
    expect(restarted.grid, saved.puzzle);
    await disposeApp(tester);
  });

  testWidgets('高阶页：设置默认难度并进入变体对局，通关计入变体纪录', (WidgetTester tester) async {
    final GameState saved = sampleVariantState();
    final SettingsController controller = testController(
      variantGames: <SudokuVariant, GameState>{SudokuVariant.killer: saved},
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-settings')));
    await tester.pumpAndSettle();
    final Finder settingsDifficulty = find.byKey(
      const Key('settings-difficulty-hard'),
    );
    await tester.ensureVisible(settingsDifficulty);
    await tester.pumpAndSettle();
    await tester.tap(settingsDifficulty);
    await tester.pumpAndSettle();
    expect(controller.defaultDifficulty, Difficulty.hard);

    await tester.tap(find.byKey(const Key('nav-advanced')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('advanced-difficulty-hard')), findsNothing);
    expect(find.text(t.defaultDifficulty), findsNothing);
    expect(find.text(t.variantName(SudokuVariant.killer)), findsOneWidget);
    expect(find.text(t.variantDesc(SudokuVariant.killer)), findsOneWidget);
    expect(find.text(t.inProgress), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('variant-desc-killer'))).dy,
      greaterThan(tester.getTopLeft(find.text(t.continueLabel)).dy),
    );

    await tester.tap(find.byKey(const Key('variant-card-killer')));
    await tester.pumpAndSettle();
    expect(find.text(t.variantName(SudokuVariant.killer)), findsWidgets);
    expect(find.byKey(const Key('game-loading')), findsNothing);
    expect(find.byType(SudokuBoard), findsOneWidget);

    final int lastDigit = saved.solution[8][8];
    await tester.tap(find.byKey(Key('game-num-$lastDigit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('win-dialog')), findsOneWidget);
    expect(controller.variantWinsOf(SudokuVariant.killer), 1);
    expect(
      controller.variantBestTime(SudokuVariant.killer, Difficulty.easy),
      0,
    );
    expect(controller.savedVariantGame(SudokuVariant.killer), isNull);
    expect(controller.data.recent.first.variant, SudokuVariant.killer);

    await tester.tap(find.byKey(const Key('win-back')));
    await tester.pumpAndSettle();
    expect(find.text(t.advancedTitle), findsWidgets);
    await disposeApp(tester);
  });

  testWidgets('排行页展示最佳纪录与最近记录', (WidgetTester tester) async {
    final SettingsController controller = SettingsController(
      initialData: AppData.initial().copyWith(
        welcomed: true,
        wins: <GridSize, int>{GridSize.four: kUnlockWins, GridSize.six: 1},
        bestTimes: <GridSize, Map<Difficulty, int>>{
          GridSize.four: <Difficulty, int>{
            Difficulty.easy: 65,
            Difficulty.medium: 100,
          },
          GridSize.six: <Difficulty, int>{Difficulty.easy: 180},
        },
        variantWins: <SudokuVariant, int>{
          SudokuVariant.killer: 2,
          SudokuVariant.sandwich: 1,
        },
        variantBestTimes: <SudokuVariant, Map<Difficulty, int>>{
          SudokuVariant.killer: <Difficulty, int>{Difficulty.hard: 123},
          SudokuVariant.sandwich: <Difficulty, int>{Difficulty.medium: 300},
        },
        recent: <RecentRecord>[
          RecentRecord(
            size: GridSize.four,
            difficulty: Difficulty.easy,
            seconds: 65,
            at: DateTime(2025, 6, 1, 12).millisecondsSinceEpoch,
          ),
          RecentRecord(
            size: GridSize.six,
            difficulty: Difficulty.easy,
            seconds: 180,
            at: DateTime(2025, 6, 2, 12).millisecondsSinceEpoch,
          ),
          RecentRecord(
            size: GridSize.nine,
            difficulty: Difficulty.medium,
            seconds: 300,
            at: DateTime(2025, 6, 3, 12).millisecondsSinceEpoch,
            variant: SudokuVariant.sandwich,
          ),
        ],
      ),
      store: MemoryStore(),
    );
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-ranking')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('best-4-easy')), findsOneWidget);
    expect(find.byKey(const Key('best-4-medium')), findsOneWidget);
    expect(find.byKey(const Key('best-6-easy')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('best-4-easy')),
        matching: find.text(formatTime(65)),
      ),
      findsOneWidget,
    );
    expect(find.text(formatTime(100)), findsWidgets);
    expect(find.text(formatTime(180)), findsWidgets);
    expect(find.text(t.variantBestTimesTitle), findsOneWidget);
    for (final SudokuVariant variant in SudokuVariant.all) {
      expect(
        find.byKey(Key('variant-best-${variant.code}-easy')),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('variant-best-killer-hard')),
        matching: find.text(formatTime(123)),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('variant-best-sandwich-medium')),
        matching: find.text(formatTime(300)),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('variant-stat-wins-killer')))
          .data,
      t.winsCount(2),
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('variant-stat-wins-sandwich')))
          .data,
      t.winsCount(1),
    );
    expect(find.text(t.variantName(SudokuVariant.sandwich)), findsNWidgets(2));
    await disposeApp(tester);
  });

  testWidgets('棋盘可渲染十四种变体规则叠加层（含上下 / 左右镜像）', (WidgetTester tester) async {
    final GameState base = sampleVariantState();
    GameState stateFor(VariantSpec spec) => GameState(
      size: GridSize.nine,
      puzzle: base.puzzle,
      solution: base.solution,
      grid: base.solution,
      notes: emptyNotes(GridSize.nine),
      difficulty: Difficulty.easy,
      elapsed: 0,
      solved: false,
      variant: spec.variant,
      spec: spec,
    );
    final VariantSpec cageSpec = VariantSpec(
      variant: SudokuVariant.killer,
      cages: <Cage>[
        for (int r = 0; r < 9; r++)
          Cage(cells: <int>[for (int c = 0; c < 9; c++) r * 9 + c], target: 45),
      ],
    );
    final List<VariantSpec> specs = <VariantSpec>[
      cageSpec,
      VariantSpec(
        variant: SudokuVariant.product,
        cages: <Cage>[
          for (int r = 0; r < 9; r++)
            Cage(
              cells: <int>[for (int c = 0; c < 9; c++) r * 9 + c],
              target: 362880,
            ),
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.arrow,
        arrows: <Arrow>[
          Arrow(circle: 0, arm: <int>[1, 2, 3]),
          Arrow(circle: 80, arm: <int>[71]),
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.sandwich,
        rowClues: <int?>[10, null, 0, null, null, null, null, null, 35],
        colClues: <int?>[null, 12, null, null, null, null, null, null, 8],
      ),
      const VariantSpec(variant: SudokuVariant.diagonal),
      VariantSpec(
        variant: SudokuVariant.jigsaw,
        regions: <List<int>>[
          <int>[0, 1, 2, 3, 5, 6, 7, 8, 80],
          ...kStandardBoxRegions.sublist(1, 8),
          <int>[4, 60, 61, 62, 69, 70, 71, 78, 79],
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.thermo,
        thermos: <Thermo>[
          Thermo(cells: <int>[0, 1, 2, 11]),
          Thermo(cells: <int>[20, 29]),
        ],
      ),
      const VariantSpec(variant: SudokuVariant.antiKnight),
      const VariantSpec(variant: SudokuVariant.antiKing),
      const VariantSpec(variant: SudokuVariant.nonConsecutive),
      const VariantSpec(
        variant: SudokuVariant.kropki,
        kropkiDots: <KropkiDot>[
          KropkiDot(a: 0, b: 1, kind: KropkiKind.white),
          KropkiDot(a: 4, b: 13, kind: KropkiKind.black),
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.vx,
        vxClues: <VxClue>[
          VxClue(a: 0, b: 1, kind: VxKind.v),
          VxClue(a: 10, b: 19, kind: VxKind.x),
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.germanWhisper,
        whispers: <WhisperLine>[
          WhisperLine(cells: <int>[0, 1, 2]),
          WhisperLine(cells: <int>[8, 17, 26]),
        ],
      ),
      const VariantSpec(
        variant: SudokuVariant.mixed,
        cages: <Cage>[
          Cage(cells: <int>[0, 1, 2, 3, 4, 5, 6, 7, 8], target: 45),
        ],
        thermos: <Thermo>[
          Thermo(cells: <int>[9, 18, 27]),
        ],
        arrows: <Arrow>[
          Arrow(circle: 20, arm: <int>[29, 38]),
        ],
      ),
    ];
    for (final VariantSpec spec in specs) {
      for (final Axis? mirror in <Axis?>[
        null,
        Axis.vertical,
        Axis.horizontal,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 420,
                  height: 420,
                  child: SudokuBoard(
                    state: stateFor(spec),
                    selected: null,
                    conflicts: const <int>{},
                    onTapCell: (int r, int c) {},
                    mirrorAxis: mirror,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('棋盘上下 / 左右镜像映射位置并保持逻辑点击', (WidgetTester tester) async {
    final List<(int, int)> taps = <(int, int)>[];
    final GameState state = createState(samplePuzzle());

    Future<void> pumpBoard(Axis? mirror) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 280,
                height: 280,
                child: SudokuBoard(
                  state: state,
                  selected: null,
                  conflicts: const <int>{},
                  onTapCell: (int r, int c) => taps.add((r, c)),
                  mirrorAxis: mirror,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await pumpBoard(null);
    final Rect board = tester.getRect(find.byType(SudokuBoard));
    final Rect normal00 = tester.getRect(find.byKey(const Key('cell-0-0')));
    expect(normal00.center.dx, lessThan(board.center.dx));
    expect(normal00.center.dy, lessThan(board.center.dy));

    await pumpBoard(Axis.vertical);
    final Rect vertical00 = tester.getRect(find.byKey(const Key('cell-0-0')));
    expect(vertical00.center.dx, closeTo(normal00.center.dx, 0.1));
    expect(vertical00.center.dy, greaterThan(board.center.dy));
    await tester.tap(find.byKey(const Key('cell-0-0')));
    expect(taps.last, (0, 0));

    await pumpBoard(Axis.horizontal);
    final Rect horizontal00 = tester.getRect(find.byKey(const Key('cell-0-0')));
    expect(horizontal00.center.dx, greaterThan(board.center.dx));
    expect(horizontal00.center.dy, closeTo(normal00.center.dy, 0.1));
    await tester.tap(find.byKey(const Key('cell-0-0')));
    expect(taps.last, (0, 0));
  });

  testWidgets('空数据排行页正常展示', (WidgetTester tester) async {
    final SettingsController controller = testController();
    await pumpApp(tester, controller);
    await tester.tap(find.byKey(const Key('nav-ranking')));
    await tester.pumpAndSettle();
    expect(find.text(t.rankingTitle), findsWidgets);
    expect(find.byKey(const Key('best-4-easy')), findsOneWidget);
    expect(find.text(t.variantBestTimesTitle), findsOneWidget);
    expect(find.byKey(const Key('variant-best-killer-easy')), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('Android 平板显示对战入口并可打开设置进入对战', (WidgetTester tester) async {
    await withPlatform(TargetPlatform.android, () async {
      final MemoryStore store = MemoryStore();
      final SettingsController controller = testController(
        store: store,
        wins: <GridSize, int>{GridSize.four: kUnlockWins},
      );
      setLogicalSize(tester, const Size(1024, 768));
      await pumpApp(tester, controller, size: const Size(1024, 768));

      expect(find.byKey(const Key('grid-battle-4')), findsOneWidget);
      expect(find.byKey(const Key('grid-battle-6')), findsOneWidget);
      expect(find.byKey(const Key('grid-battle-9')), findsNothing);

      await tester.tap(find.byKey(const Key('nav-advanced')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('variant-battle-killer')), findsOneWidget);
      expect(find.byKey(const Key('variant-battle-mixed')), findsOneWidget);

      // 高阶变体打开设置对话框后取消。
      await tester.tap(find.byKey(const Key('variant-battle-killer')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-setup-dialog')), findsOneWidget);
      expect(find.text(t.variantName(SudokuVariant.killer)), findsWidgets);
      final Rect setupActions = tester.getRect(
        find.byKey(const Key('battle-setup-actions')),
      );
      expect(setupActions.center.dx, closeTo(512, 1));
      expect(setupActions.width, lessThanOrEqualTo(250.1));
      expect(
        tester.getRect(find.byKey(const Key('battle-setup-start'))).center.dx,
        closeTo(512, 1),
      );
      await tester.tap(find.byKey(const Key('battle-setup-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-setup-dialog')), findsNothing);

      await tester.tap(find.byKey(const Key('nav-learn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('grid-battle-4')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-setup-dialog')), findsOneWidget);

      await tester.tap(find.byKey(const Key('battle-setup-difficulty-medium')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('battle-color-1-2')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('battle-color-2-3')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('battle-setup-start')));
      await tester.pumpAndSettle();

      expect(controller.battleColor1, kBattleColorValues[2]);
      expect(controller.battleColor2, kBattleColorValues[3]);
      expect(find.byKey(const Key('battle-pane-1')), findsOneWidget);
      expect(find.byKey(const Key('battle-pane-2')), findsOneWidget);
      expect(find.byType(SudokuBoard), findsNWidgets(2));
      final List<SudokuBoard> boards = tester
          .widgetList<SudokuBoard>(find.byType(SudokuBoard))
          .toList();
      expect(boards[0].accent, battleColorOf(kBattleColorValues[2]));
      expect(boards[1].accent, battleColorOf(kBattleColorValues[3]));

      // 双方独立计步：玩家 1 填一格后玩家 2 仍为 0。
      final SudokuBoard board1 = boards[0];
      final (int r, int c) = _firstEmpty(board1.state.grid);
      final int digit = board1.state.solution[r][c];
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('battle-pane-1')),
          matching: find.byKey(Key('cell-$r-$c')),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(Key('battle-p1-digit-$digit')));
      await tester.pump();
      expect(
        textOf(tester, const Key('battle-p1-steps')),
        '${t.battleStepsLabel} 1',
      );
      expect(
        textOf(tester, const Key('battle-p2-steps')),
        '${t.battleStepsLabel} 0',
      );

      // 退出确认后返回入门页。
      await tester.tap(find.byKey(const Key('battle-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-action')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('battle-pane-1')), findsNothing);
      expect(find.byKey(const Key('nav-learn')), findsOneWidget);
      await disposeApp(tester);
    });
  });

  testWidgets('手机与桌面平台不显示对战入口', (WidgetTester tester) async {
    await withPlatform(TargetPlatform.android, () async {
      final SettingsController controller = testController(
        wins: <GridSize, int>{GridSize.four: kUnlockWins},
      );
      setLogicalSize(tester, const Size(400, 860));
      await pumpApp(tester, controller, size: const Size(400, 860));
      expect(find.byKey(const Key('grid-battle-4')), findsNothing);
      expect(find.byKey(const Key('grid-battle-6')), findsNothing);
      await tester.tap(find.byKey(const Key('nav-advanced')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('variant-battle-killer')), findsNothing);
      await disposeApp(tester);

      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      setLogicalSize(tester, const Size(1120, 900));
      await pumpApp(tester, controller, size: const Size(1120, 900));
      expect(find.byKey(const Key('grid-battle-4')), findsNothing);
      await tester.tap(find.byKey(const Key('nav-advanced')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('variant-battle-killer')), findsNothing);
      await disposeApp(tester);
    });
  });

  testWidgets('对战页横屏左右分区、双方独立操作并展示率先完成结果', (WidgetTester tester) async {
    setLogicalSize(tester, const Size(1024, 768));
    await tester.binding.setSurfaceSize(const Size(1024, 768));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final SettingsController controller = testController();
    final Puzzle puzzle = generatePuzzle(
      Difficulty.easy,
      size: GridSize.four,
      seed: 7,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BattlePage(
          controller: controller,
          size: GridSize.four,
          difficulty: Difficulty.easy,
          color1: kBattleColor1Default,
          color2: kBattleColor2Default,
          seed: 7,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.byKey(const Key('battle-layout-landscape')), findsOneWidget);
    final Rect pane1 = tester.getRect(find.byKey(const Key('battle-pane-1')));
    final Rect pane2 = tester.getRect(find.byKey(const Key('battle-pane-2')));
    expect(pane1.left, lessThan(pane2.left));
    expect(pane1.right, lessThanOrEqualTo(pane2.left));
    expect(pane1.width, greaterThan(250));
    expect(pane2.width, greaterThan(250));
    final List<SudokuBoard> boards = tester
        .widgetList<SudokuBoard>(find.byType(SudokuBoard))
        .toList();
    expect(boards[0].mirrorAxis, isNull);
    expect(boards[1].mirrorAxis, isNull);
    final Finder p1Rotated = find.byKey(const Key('battle-p1-rotated'));
    expect(tester.widget<RotatedBox>(p1Rotated).quarterTurns, 2);
    expect(
      find.descendant(
        of: p1Rotated,
        matching: find.byKey(const Key('battle-pane-1')),
      ),
      findsOneWidget,
    );
    for (final String key in <String>[
      'battle-p1-time',
      'battle-p1-steps',
      'battle-p1-digit-1',
      'battle-p1-notes',
      'battle-p1-erase',
      'battle-p1-undo',
    ]) {
      expect(
        find.descendant(of: p1Rotated, matching: find.byKey(Key(key))),
        findsOneWidget,
        reason: '$key 应随玩家一区域一起旋转',
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const Key('battle-pane-2')),
        matching: find.byType(RotatedBox),
      ),
      findsNothing,
    );
    final Rect board1 = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('battle-pane-1')),
        matching: find.byType(SudokuBoard),
      ),
    );
    final Rect cell00P1 = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('battle-pane-1')),
        matching: find.byKey(const Key('cell-0-0')),
      ),
    );
    expect(cell00P1.center.dx, greaterThan(board1.center.dx));
    expect(cell00P1.center.dy, greaterThan(board1.center.dy));
    final Rect board2 = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('battle-pane-2')),
        matching: find.byType(SudokuBoard),
      ),
    );
    final Rect cell00P2 = tester.getRect(
      find.descendant(
        of: find.byKey(const Key('battle-pane-2')),
        matching: find.byKey(const Key('cell-0-0')),
      ),
    );
    expect(cell00P2.center.dx, lessThan(board2.center.dx));
    expect(cell00P2.center.dy, lessThan(board2.center.dy));

    final List<(int, int)> empties = <(int, int)>[];
    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 4; c++) {
        if (puzzle.puzzle[r][c] == 0) empties.add((r, c));
      }
    }

    Future<void> solveCell(int player, int r, int c) async {
      await tester.tap(
        find.descendant(
          of: find.byKey(Key('battle-pane-$player')),
          matching: find.byKey(Key('cell-$r-$c')),
        ),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(Key('battle-p$player-digit-${puzzle.solution[r][c]}')),
      );
      await tester.pump();
    }

    for (final (int r, int c) in empties) {
      await solveCell(1, r, c);
    }
    await tester.pumpAndSettle();

    // 玩家一率先完成，立即弹出结果弹窗并展示其代表色。
    expect(find.byKey(const Key('battle-result-dialog')), findsOneWidget);
    expect(find.byKey(const Key('battle-p1-done')), findsOneWidget);
    expect(find.byKey(const Key('battle-p2-done')), findsNothing);
    final Rect resultActions = tester.getRect(
      find.byKey(const Key('battle-result-actions')),
    );
    expect(resultActions.center.dx, closeTo(512, 1));
    expect(resultActions.width, lessThanOrEqualTo(250.1));
    expect(
      tester.getRect(find.byKey(const Key('battle-result-again'))).center.dx,
      closeTo(512, 1),
    );
    expect(find.text(t.battleResultTitle), findsOneWidget);
    expect(find.text(t.battleWinner(t.battlePlayer(1))), findsOneWidget);
    expect(find.text(t.battleWinReasonFirst), findsOneWidget);
    final Container winnerColor = tester.widget<Container>(
      find.byKey(const Key('battle-result-winner-color')),
    );
    expect(
      (winnerColor.decoration! as BoxDecoration).color,
      battleColorOf(kBattleColor1Default),
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('battle-result-back')),
        matching: find.text(t.battleExitAction),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('battle-result-again')),
        matching: find.text(t.restartLabel),
      ),
      findsOneWidget,
    );
    expect(
      find.text(t.battleStatLine(formatTime(0), empties.length)),
      findsOneWidget,
    );
    expect(find.text(t.battleStatLine(formatTime(0), 0)), findsOneWidget);

    // 重新开始：重新生成同一难度的新对战并清空进度。
    await tester.tap(find.byKey(const Key('battle-result-again')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('battle-result-dialog')), findsNothing);
    expect(find.byKey(const Key('battle-pane-1')), findsOneWidget);
    expect(
      textOf(tester, const Key('battle-p1-steps')),
      '${t.battleStepsLabel} 0',
    );
    expect(
      textOf(tester, const Key('battle-p2-steps')),
      '${t.battleStepsLabel} 0',
    );

    // 重新开始后由玩家二率先完成，结果弹窗应展示玩家二的颜色。
    for (final (int r, int c) in empties) {
      await solveCell(2, r, c);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('battle-result-dialog')), findsOneWidget);
    expect(find.text(t.battleWinner(t.battlePlayer(2))), findsOneWidget);
    final Container winnerColor2 = tester.widget<Container>(
      find.byKey(const Key('battle-result-winner-color')),
    );
    expect(
      (winnerColor2.decoration! as BoxDecoration).color,
      battleColorOf(kBattleColor2Default),
    );
    expect(find.byKey(const Key('battle-p2-done')), findsOneWidget);
    expect(find.byKey(const Key('battle-p1-done')), findsNothing);
    await disposeApp(tester);
  });

  testWidgets('设置页可修改双方对战颜色（仅平板显示）', (WidgetTester tester) async {
    await withPlatform(TargetPlatform.android, () async {
      final SettingsController controller = testController();
      setLogicalSize(tester, const Size(1024, 768));
      await pumpApp(tester, controller, size: const Size(1024, 768));
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text(t.battleColorsTitle), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('settings-battle-color-1-4')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-battle-color-1-4')));
      await tester.pump();
      expect(controller.battleColor1, kBattleColorValues[4]);

      await tester.ensureVisible(
        find.byKey(const Key('settings-battle-color-2-6')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-battle-color-2-6')));
      await tester.pump();
      expect(controller.battleColor2, kBattleColorValues[6]);
      await disposeApp(tester);
    });
  });
  testWidgets('对战双方独立计时，解出后停表', (WidgetTester tester) async {
    setLogicalSize(tester, const Size(1024, 768));
    final SettingsController controller = testController();
    final Puzzle puzzle = generatePuzzle(
      Difficulty.easy,
      size: GridSize.four,
      seed: 9,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BattlePage(
          controller: controller,
          size: GridSize.four,
          difficulty: Difficulty.easy,
          color1: kBattleColor1Default,
          color2: kBattleColor2Default,
          seed: 9,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final String initial1 = textOf(tester, const Key('battle-p1-time'));
    final String initial2 = textOf(tester, const Key('battle-p2-time'));
    await tester.pump(const Duration(seconds: 1));
    final String tick1 = textOf(tester, const Key('battle-p1-time'));
    final String tick2 = textOf(tester, const Key('battle-p2-time'));
    expect(tick1, isNot(initial1));
    expect(tick2, isNot(initial2));
    expect(tick1, tick2);

    for (int r = 0; r < 4; r++) {
      for (int c = 0; c < 4; c++) {
        if (puzzle.puzzle[r][c] != 0) continue;
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('battle-pane-1')),
            matching: find.byKey(Key('cell-$r-$c')),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.byKey(Key('battle-p1-digit-${puzzle.solution[r][c]}')),
        );
        await tester.pump();
      }
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('battle-p1-done')), findsOneWidget);
    expect(find.byKey(const Key('battle-result-dialog')), findsOneWidget);
    final String frozen1 = textOf(tester, const Key('battle-p1-time'));
    final String frozen2 = textOf(tester, const Key('battle-p2-time'));
    await tester.pump(const Duration(seconds: 1));
    expect(textOf(tester, const Key('battle-p1-time')), frozen1);
    expect(textOf(tester, const Key('battle-p2-time')), frozen2);
    await disposeApp(tester);
  });

  testWidgets('对战页在平板横竖屏与 6×6 / 9×9 下无布局溢出', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final Size size in <Size>[
      const Size(600, 960),
      const Size(960, 600),
      const Size(800, 1200),
    ]) {
      tester.view.physicalSize = size;
      for (final GridSize gridSize in <GridSize>[GridSize.six, GridSize.nine]) {
        await tester.pumpWidget(
          MaterialApp(
            home: BattlePage(
              controller: testController(),
              size: gridSize,
              difficulty: Difficulty.easy,
              color1: kBattleColor1Default,
              color2: kBattleColor2Default,
              seed: 11,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '$gridSize @ $size 存在布局异常',
        );
        final bool portrait = size.height >= size.width;
        expect(
          find.byKey(
            Key(
              portrait ? 'battle-layout-portrait' : 'battle-layout-landscape',
            ),
          ),
          findsOneWidget,
        );
        final Rect pane = tester.getRect(
          find.byKey(const Key('battle-pane-1')),
        );
        final Rect pane2 = tester.getRect(
          find.byKey(const Key('battle-pane-2')),
        );
        if (portrait) {
          expect(pane.top, lessThan(pane2.top));
          expect(pane.bottom, lessThanOrEqualTo(pane2.top));
        } else {
          expect(pane.left, lessThan(pane2.left));
          expect(pane.right, lessThanOrEqualTo(pane2.left));
        }
        final List<SudokuBoard> boards = tester
            .widgetList<SudokuBoard>(find.byType(SudokuBoard))
            .toList();
        expect(boards.first.mirrorAxis, isNull);
        expect(boards.last.mirrorAxis, isNull);
        expect(
          tester
              .widget<RotatedBox>(find.byKey(const Key('battle-p1-rotated')))
              .quarterTurns,
          2,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('battle-pane-2')),
            matching: find.byType(RotatedBox),
          ),
          findsNothing,
        );
        final Rect board = tester.getRect(find.byType(SudokuBoard).first);
        expect(board.left, greaterThanOrEqualTo(pane.left));
        expect(board.right, lessThanOrEqualTo(pane.right));
        expect(board.top, greaterThanOrEqualTo(pane.top));
        expect(board.bottom, lessThanOrEqualTo(pane.bottom));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    }
  });
}

(int, int) _firstEmpty(List<List<int>> grid) {
  for (int r = 0; r < grid.length; r++) {
    for (int c = 0; c < grid[r].length; c++) {
      if (grid[r][c] == 0) return (r, c);
    }
  }
  return (0, 0);
}

Future<void> withPlatform(
  TargetPlatform platform,
  Future<void> Function() body,
) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

void setLogicalSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}
