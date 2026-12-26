import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/l10n/app_language.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/state/battle_controller.dart';
import 'package:magic_sudoku/state/settings_controller.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';
import 'package:magic_sudoku/sudoku/variant_data.dart';
import 'package:magic_sudoku/sudoku/variant_logic.dart';
import 'package:magic_sudoku/theme/battle_colors.dart';

import 'test_helpers.dart';

void main() {
  group('AppData 对战颜色', () {
    test('颜色持久化往返、重置进度保留、非法值回退默认', () {
      final AppData data = AppData.initial().copyWith(
        battleColor1: kBattleColorValues[2],
        battleColor2: kBattleColorValues[6],
      );
      final AppData restored = AppData.fromJson(
        data.toJson(),
        fallbackLanguage: AppLanguage.zhHans,
      );
      expect(restored.battleColor1, kBattleColorValues[2]);
      expect(restored.battleColor2, kBattleColorValues[6]);

      final AppData reset = restored.resetProgress();
      expect(reset.battleColor1, kBattleColorValues[2]);
      expect(reset.battleColor2, kBattleColorValues[6]);

      final AppData malformed = AppData.fromJson(<String, Object?>{
        'battleColor1': 'oops',
        'battleColor2': -1,
      }, fallbackLanguage: AppLanguage.zhHans);
      expect(malformed.battleColor1, kBattleColor1Default);
      expect(malformed.battleColor2, kBattleColor2Default);
    });

    test('SettingsController 更新并落盘对战颜色', () async {
      final MemoryStore store = MemoryStore();
      final SettingsController controller = testController(store: store);
      await controller.setBattleColors(
        kBattleColorValues[3],
        kBattleColorValues[5],
      );
      expect(controller.battleColor1, kBattleColorValues[3]);
      expect(controller.battleColor2, kBattleColorValues[5]);
      expect(store.contents, contains('battleColor1'));
      expect(store.contents, contains('battleColor2'));
    });
  });

  group('BattleOutcome.compare', () {
    test('用时少者胜', () {
      final BattleOutcome outcome = BattleOutcome.compare(
        player1Time: 30,
        player1Steps: 45,
        player2Time: 35,
        player2Steps: 20,
      );
      expect(outcome.winner, BattleWinner.player1);
      expect(outcome.winnerPlayer, 1);
      expect(outcome.decidedBySteps, isFalse);
      expect(outcome.isTie, isFalse);
    });

    test('用时相同则步骤少者胜', () {
      final BattleOutcome outcome = BattleOutcome.compare(
        player1Time: 40,
        player1Steps: 50,
        player2Time: 40,
        player2Steps: 48,
      );
      expect(outcome.winner, BattleWinner.player2);
      expect(outcome.winnerPlayer, 2);
      expect(outcome.decidedBySteps, isTrue);
    });

    test('用时与步骤完全相同则平局', () {
      final BattleOutcome outcome = BattleOutcome.compare(
        player1Time: 40,
        player1Steps: 50,
        player2Time: 40,
        player2Steps: 50,
      );
      expect(outcome.winner, BattleWinner.tie);
      expect(outcome.winnerPlayer, 0);
      expect(outcome.isTie, isTrue);
    });
  });

  group('BattleController', () {
    test('双方共享同一道题但状态独立，单独计步与撤销', () {
      final SettingsController settings = testController();
      final BattleController battle = BattleController.classic(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(battle.dispose);

      expect(battle.player1.selected, (0, 1));
      expect(battle.player2.selected, (0, 1));
      expect(battle.elapsed1, 0);
      expect(battle.elapsed2, 0);

      // 玩家 1 填入一个错误数字后撤销，步骤回退。
      battle.enterDigit(1, 1);
      expect(battle.player1.state.grid[0][1], 1);
      expect(battle.steps1, 1);
      expect(battle.player2.state.grid[0][1], 0);
      expect(battle.steps2, 0);
      expect(
        battle.player1.state.grid,
        isNot(equals(battle.player2.state.grid)),
      );

      expect(battle.undo(1), isTrue);
      expect(battle.player1.state.grid[0][1], 0);
      expect(battle.steps1, 0);
      expect(battle.undo(1), isFalse);

      // 候选模式：候选切换不算步骤。
      battle.toggleNotes(2);
      expect(battle.player2.notesMode, isTrue);
      battle.enterDigit(2, 3);
      expect(battle.player2.state.grid[0][1], 0);
      expect(battle.player2.state.notes[0][1], 1 << 2);
      expect(battle.steps2, 0);
      battle.erase(2);
      expect(battle.player2.state.notes[0][1], 0);
      expect(battle.steps2, 0);
      expect(battle.player2.notesMode, isTrue);
    });

    test('双方都完成才给出结果，步骤多者告负', () {
      final SettingsController settings = testController();
      final BattleController battle = BattleController.classic(
        settings: settings,
        puzzle: samplePuzzle(),
      );
      addTearDown(battle.dispose);

      final List<(int, int)> empties = <(int, int)>[];
      for (int r = 0; r < 4; r++) {
        for (int c = 0; c < 4; c++) {
          if (samplePuzzle4[r][c] == 0) empties.add((r, c));
        }
      }

      // 玩家 2 先填错一次，导致步骤更多。
      final (int r0, int c0) = empties.first;
      battle.select(2, r0, c0);
      battle.enterDigit(2, 1);
      battle.enterDigit(2, sampleSolution4[r0][c0]);

      for (final (int r, int c) in empties) {
        battle.select(1, r, c);
        battle.enterDigit(1, sampleSolution4[r][c]);
      }
      expect(battle.player1.solved, isTrue);
      expect(battle.finished, isFalse);
      expect(battle.outcome, isNull);

      for (final (int r, int c) in empties) {
        if (r == r0 && c == c0) continue;
        battle.select(2, r, c);
        battle.enterDigit(2, sampleSolution4[r][c]);
      }
      expect(battle.player2.solved, isTrue);
      expect(battle.finished, isTrue);
      final BattleOutcome outcome = battle.outcome!;
      expect(outcome.player1Time, 0);
      expect(outcome.player2Time, 0);
      expect(outcome.player1Steps, empties.length);
      expect(outcome.player2Steps, empties.length + 1);
      expect(outcome.winner, BattleWinner.player1);
      expect(outcome.decidedBySteps, isTrue);
    });

    test('变体对战使用同一道变体题并保留变体规则', () {
      final GameState nearDone = sampleVariantState();
      final VariantPuzzle puzzle = VariantPuzzle(
        difficulty: nearDone.difficulty,
        puzzle: nearDone.puzzle,
        solution: nearDone.solution,
        clues: 80,
        seed: 123,
        spec: nearDone.spec!,
      );
      final BattleController battle = BattleController.variant(
        settings: testController(),
        puzzle: puzzle,
      );
      addTearDown(battle.dispose);
      expect(battle.player1.state.variant, SudokuVariant.killer);
      expect(battle.player1.state.spec, isNotNull);
      expect(battle.player1.state.puzzle, equals(battle.player2.state.puzzle));

      // 只差 (8, 8) 一格，双方各填正确数字即可完成。
      final int answer = nearDone.solution[8][8];
      battle.select(1, 8, 8);
      battle.enterDigit(1, answer);
      expect(battle.player1.solved, isTrue);
      expect(battle.player2.solved, isFalse);
      battle.select(2, 8, 8);
      battle.enterDigit(2, answer);
      expect(battle.finished, isTrue);
      expect(battle.outcome!.isTie, isTrue);
    });
  });
}
