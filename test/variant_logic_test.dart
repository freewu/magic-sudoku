import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/l10n/app_language.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/state/game_controller.dart';
import 'package:magic_sudoku/state/settings_controller.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';
import 'package:magic_sudoku/sudoku/variant_data.dart';
import 'package:magic_sudoku/sudoku/variant_logic.dart';

import 'test_helpers.dart';

void main() {
  group('VariantSpec 序列化', () {
    test('合法规则 JSON 往返', () {
      final VariantSpec killer = VariantSpec(
        variant: SudokuVariant.killer,
        cages: <Cage>[
          Cage(cells: <int>[0, 1, 2, 3, 4, 5, 6, 7, 8], target: 45),
          for (int r = 1; r < 9; r++)
            Cage(
              cells: <int>[for (int c = 0; c < 9; c++) r * 9 + c],
              target: 45,
            ),
        ],
      );
      final VariantSpec? restoredKiller = VariantSpec.fromJson(
        jsonDecode(jsonEncode(killer.toJson())),
        SudokuVariant.killer,
      );
      expect(restoredKiller, isNotNull);
      expect(restoredKiller!.cages, killer.cages);

      final VariantSpec arrow = VariantSpec(
        variant: SudokuVariant.arrow,
        arrows: const <Arrow>[
          Arrow(circle: 0, arm: <int>[1, 2, 3]),
          Arrow(circle: 80, arm: <int>[79, 78]),
        ],
      );
      final VariantSpec? restoredArrow = VariantSpec.fromJson(
        jsonDecode(jsonEncode(arrow.toJson())),
        SudokuVariant.arrow,
      );
      expect(restoredArrow, isNotNull);
      expect(restoredArrow!.arrows, arrow.arrows);

      final VariantSpec sandwich = VariantSpec(
        variant: SudokuVariant.sandwich,
        rowClues: const <int?>[10, null, 0, null, null, null, null, null, 35],
        colClues: const <int?>[null, 12, null, null, null, null, null, null, 8],
      );
      final VariantSpec? restoredSandwich = VariantSpec.fromJson(
        jsonDecode(jsonEncode(sandwich.toJson())),
        SudokuVariant.sandwich,
      );
      expect(restoredSandwich, isNotNull);
      expect(restoredSandwich!.rowClue(0), 10);
      expect(restoredSandwich.rowClue(1), isNull);
      expect(restoredSandwich.rowClue(2), 0);
      expect(restoredSandwich.rowClue(8), 35);
      expect(restoredSandwich.colClue(1), 12);
      expect(restoredSandwich.colClue(8), 8);
    });

    test('对角线 / 拼图规则 JSON 往返', () {
      const VariantSpec diagonal = VariantSpec(variant: SudokuVariant.diagonal);
      final VariantSpec? restoredDiagonal = VariantSpec.fromJson(
        jsonDecode(jsonEncode(diagonal.toJson())),
        SudokuVariant.diagonal,
      );
      expect(restoredDiagonal, isNotNull);
      expect(restoredDiagonal!.variant, SudokuVariant.diagonal);
      expect(restoredDiagonal.hasDiagonal, isTrue);

      final VariantSpec jigsaw = VariantSpec(
        variant: SudokuVariant.jigsaw,
        regions: kStandardBoxRegions,
      );
      final VariantSpec? restoredJigsaw = VariantSpec.fromJson(
        jsonDecode(jsonEncode(jigsaw.toJson())),
        SudokuVariant.jigsaw,
      );
      expect(restoredJigsaw, isNotNull);
      expect(restoredJigsaw!.regions.length, 9);
      expect(restoredJigsaw.regions.first, kStandardBoxRegions.first);
    });

    test('新增约束规则 JSON 往返', () {
      final VariantSpec thermo = VariantSpec(
        variant: SudokuVariant.thermo,
        thermos: const <Thermo>[
          Thermo(cells: <int>[0, 1, 2]),
          Thermo(cells: <int>[9, 10]),
        ],
      );
      final VariantSpec? restoredThermo = VariantSpec.fromJson(
        jsonDecode(jsonEncode(thermo.toJson())),
        SudokuVariant.thermo,
      );
      expect(restoredThermo, isNotNull);
      expect(restoredThermo!.thermos, thermo.thermos);
      expect(restoredThermo.hasThermos, isTrue);

      final VariantSpec kropki = VariantSpec(
        variant: SudokuVariant.kropki,
        kropkiDots: const <KropkiDot>[
          KropkiDot(a: 0, b: 1, kind: KropkiKind.white),
          KropkiDot(a: 9, b: 18, kind: KropkiKind.black),
        ],
      );
      final VariantSpec? restoredKropki = VariantSpec.fromJson(
        jsonDecode(jsonEncode(kropki.toJson())),
        SudokuVariant.kropki,
      );
      expect(restoredKropki, isNotNull);
      expect(restoredKropki!.kropkiDots, kropki.kropkiDots);
      expect(restoredKropki.hasKropki, isTrue);

      final VariantSpec vx = VariantSpec(
        variant: SudokuVariant.vx,
        vxClues: const <VxClue>[
          VxClue(a: 0, b: 1, kind: VxKind.v),
          VxClue(a: 10, b: 19, kind: VxKind.x),
        ],
      );
      final VariantSpec? restoredVx = VariantSpec.fromJson(
        jsonDecode(jsonEncode(vx.toJson())),
        SudokuVariant.vx,
      );
      expect(restoredVx, isNotNull);
      expect(restoredVx!.vxClues, vx.vxClues);
      expect(restoredVx.hasVx, isTrue);

      final VariantSpec whisper = VariantSpec(
        variant: SudokuVariant.germanWhisper,
        whispers: const <WhisperLine>[
          WhisperLine(cells: <int>[0, 1, 2]),
          WhisperLine(cells: <int>[8, 17]),
        ],
      );
      final VariantSpec? restoredWhisper = VariantSpec.fromJson(
        jsonDecode(jsonEncode(whisper.toJson())),
        SudokuVariant.germanWhisper,
      );
      expect(restoredWhisper, isNotNull);
      expect(restoredWhisper!.whispers, whisper.whispers);
      expect(restoredWhisper.hasWhispers, isTrue);

      final VariantSpec mixed = VariantSpec(
        variant: SudokuVariant.mixed,
        cages: <Cage>[
          for (int r = 0; r < 9; r++)
            Cage(
              cells: <int>[for (int c = 0; c < 9; c++) r * 9 + c],
              target: 45,
            ),
        ],
        thermos: const <Thermo>[
          Thermo(cells: <int>[0, 1, 2]),
        ],
        arrows: const <Arrow>[
          Arrow(circle: 10, arm: <int>[19, 28]),
        ],
      );
      final VariantSpec? restoredMixed = VariantSpec.fromJson(
        jsonDecode(jsonEncode(mixed.toJson())),
        SudokuVariant.mixed,
      );
      expect(restoredMixed, isNotNull);
      expect(restoredMixed!.variant, SudokuVariant.mixed);
      expect(restoredMixed.hasCages, isTrue);
      expect(restoredMixed.hasThermos, isTrue);
      expect(restoredMixed.hasArrows, isTrue);
      expect(restoredMixed.isAntiKnight, isTrue);
      expect(restoredMixed.cages.length, 9);
      expect(restoredMixed.thermos.length, 1);
      expect(restoredMixed.arrows.length, 1);

      // 混合数独缺少任意一类规则均视为非法。
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'cages': mixed.cages.map((Cage c) => c.toJson()).toList(),
        }, SudokuVariant.mixed),
        isNull,
      );
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'cages': mixed.cages.map((Cage c) => c.toJson()).toList(),
          'thermos': mixed.thermos.map((Thermo t) => t.toJson()).toList(),
        }, SudokuVariant.mixed),
        isNull,
      );

      // 反马 / 反王 / 连续无需附加规则字段。
      for (final SudokuVariant variant in <SudokuVariant>[
        SudokuVariant.antiKnight,
        SudokuVariant.antiKing,
        SudokuVariant.nonConsecutive,
      ]) {
        final VariantSpec? restored = VariantSpec.fromJson(
          jsonDecode(jsonEncode(VariantSpec(variant: variant).toJson())),
          variant,
        );
        expect(restored, isNotNull);
        expect(restored!.variant, variant);
      }
    });

    test('缺失或非法规则返回 null', () {
      expect(VariantSpec.fromJson(null, SudokuVariant.killer), isNull);
      expect(
        VariantSpec.fromJson(<String, Object?>{}, SudokuVariant.killer),
        isNull,
      );
      // 笼重叠
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'cages': <Object?>[
            <String, Object?>{
              'cells': <int>[0, 1],
              'target': 3,
            },
            <String, Object?>{
              'cells': <int>[1, 2],
              'target': 3,
            },
          ],
        }, SudokuVariant.killer),
        isNull,
      );
      // 未覆盖全部 81 格
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'cages': <Object?>[
            <String, Object?>{
              'cells': <int>[0],
              'target': 1,
            },
          ],
        }, SudokuVariant.product),
        isNull,
      );
      // 箭头圆圈重复
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'arrows': <Object?>[
            <String, Object?>{
              'circle': 0,
              'arm': <int>[1],
            },
            <String, Object?>{
              'circle': 0,
              'arm': <int>[2],
            },
          ],
        }, SudokuVariant.arrow),
        isNull,
      );
      // 三明治没有任何提示
      expect(
        VariantSpec.fromJson(<String, Object?>{}, SudokuVariant.sandwich),
        isNull,
      );
      // 拼图区域缺失 / 重叠 / 不连通
      expect(
        VariantSpec.fromJson(<String, Object?>{}, SudokuVariant.jigsaw),
        isNull,
      );
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'regions': <Object?>[
            <int>[0, 1, 2, 3, 4, 5, 6, 7, 8],
            <int>[0, 10, 11, 12, 13, 14, 15, 16, 17],
            ...kStandardBoxRegions.skip(2),
          ],
        }, SudokuVariant.jigsaw),
        isNull,
      );
      // 温度计重复线 / 非相邻路径。
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'thermos': <Object?>[
            <String, Object?>{
              'cells': <int>[0, 1, 2],
            },
            <String, Object?>{
              'cells': <int>[0, 1, 2],
            },
          ],
        }, SudokuVariant.thermo),
        isNull,
      );
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'thermos': <Object?>[
            <String, Object?>{
              'cells': <int>[0, 2],
            },
          ],
        }, SudokuVariant.thermo),
        isNull,
      );
      // Kropki / V/X 重复边。
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'kropkiDots': <Object?>[
            <String, Object?>{'a': 0, 'b': 1, 'kind': 'white'},
            <String, Object?>{'a': 1, 'b': 0, 'kind': 'black'},
          ],
        }, SudokuVariant.kropki),
        isNull,
      );
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'vxClues': <Object?>[
            <String, Object?>{'a': 0, 'b': 1, 'kind': 'v'},
            <String, Object?>{'a': 0, 'b': 1, 'kind': 'x'},
          ],
        }, SudokuVariant.vx),
        isNull,
      );
      // 合法划分但区域不连通：第 0 区去掉中心 4 换成角格 80，第 8 区反向交换。
      expect(
        VariantSpec.fromJson(<String, Object?>{
          'regions': <Object?>[
            <int>[0, 1, 2, 3, 5, 6, 7, 8, 80],
            ...kStandardBoxRegions.sublist(1, 8),
            <int>[4, 60, 61, 62, 69, 70, 71, 78, 79],
          ],
        }, SudokuVariant.jigsaw),
        isNull,
      );
    });
  });

  group('变体题目生成', () {
    test('十四种变体均生成合法唯一解题', () {
      for (int i = 0; i < SudokuVariant.all.length; i++) {
        final SudokuVariant variant = SudokuVariant.all[i];
        final VariantPuzzle puzzle = generateVariantPuzzle(
          variant,
          Difficulty.easy,
          seed: 100 + i,
        );
        expect(puzzle.variant, variant);
        expect(puzzle.size, GridSize.nine);
        expect(puzzle.puzzle.length, 9);
        expect(
          puzzle.clues,
          greaterThanOrEqualTo(
            kVariantTargetGivens[variant]![Difficulty.easy]!,
          ),
        );
        expect(puzzle.clues, lessThanOrEqualTo(40));

        // 完整解合法且满足全部变体约束（拼图数独不要求标准 3×3 宫）。
        if (!puzzle.spec.isJigsaw) {
          expect(isSolvedGrid(puzzle.solution), isTrue);
        }
        expect(
          variantConstraintsSatisfied(puzzle.solution, puzzle.spec),
          isTrue,
          reason: '$variant 解不满足变体约束',
        );
        expect(
          isVariantSolved(puzzle.solution, puzzle.spec),
          isTrue,
          reason: '$variant 完整解应判定完成',
        );
        expect(
          variantConflictSet(puzzle.solution, puzzle.spec),
          isEmpty,
          reason: '$variant 完整解不应有冲突',
        );

        // 提示格与解一致，其余为空。
        int clues = 0;
        for (int r = 0; r < 9; r++) {
          for (int c = 0; c < 9; c++) {
            final int v = puzzle.puzzle[r][c];
            if (v == 0) continue;
            clues++;
            expect(v, puzzle.solution[r][c]);
          }
        }
        expect(clues, puzzle.clues);

        // 唯一解。
        expect(
          countVariantSolutions(puzzle.puzzle, puzzle.spec),
          1,
          reason: '$variant 应只有唯一解',
        );

        // 状态可序列化还原。
        final GameState state = createVariantState(puzzle);
        expect(state.variant, variant);
        expect(state.spec, isNotNull);
        final GameState? restored = normalizeState(state.toJson());
        expect(restored, isNotNull);
        expect(restored!.variant, variant);
        expect(restored.spec!.variant, variant);
        expect(restored.puzzle, state.puzzle);
        expect(restored.solution, state.solution);
        expect(restored.solved, isFalse);

        // 规则校验：错误目标值 / 不满足约束时不会判定完成。
        if (puzzle.spec.hasCages) {
          final VariantSpec bad = VariantSpec(
            variant: variant,
            cages: <Cage>[
              Cage(
                cells: puzzle.spec.cages.first.cells,
                target: puzzle.spec.cages.first.target + 1,
              ),
              ...puzzle.spec.cages.skip(1),
            ],
          );
          expect(variantConstraintsSatisfied(puzzle.solution, bad), isFalse);
          expect(variantConflictSet(puzzle.solution, bad), isNotEmpty);
        }
      }
    });

    test('对角线 / 拼图变体约束校验', () {
      // 标准数独解，但对角线存在重复数字。
      final Grid standardLatin = <List<int>>[
        for (int r = 0; r < 9; r++)
          <int>[for (int c = 0; c < 9; c++) (r * 3 + r ~/ 3 + c) % 9 + 1],
      ];
      expect(isSolvedGrid(standardLatin), isTrue);
      const VariantSpec diagonal = VariantSpec(variant: SudokuVariant.diagonal);
      expect(variantConstraintsSatisfied(standardLatin, diagonal), isFalse);
      expect(isVariantSolved(standardLatin, diagonal), isFalse);
      expect(variantConflictSet(standardLatin, diagonal), isNotEmpty);

      final VariantPuzzle diagonalPuzzle = generateVariantPuzzle(
        SudokuVariant.diagonal,
        Difficulty.easy,
        seed: 301,
      );
      expect(
        isVariantSolved(diagonalPuzzle.solution, diagonalPuzzle.spec),
        isTrue,
      );
      expect(
        isPeerCell(0, 0, 4, 4, GridSize.nine, diagonalPuzzle.spec),
        isTrue,
      );
      expect(
        isPeerCell(0, 0, 0, 4, GridSize.nine, diagonalPuzzle.spec),
        isTrue,
      );
      expect(
        isPeerCell(0, 0, 4, 2, GridSize.nine, diagonalPuzzle.spec),
        isFalse,
      );

      final VariantPuzzle jigsawPuzzle = generateVariantPuzzle(
        SudokuVariant.jigsaw,
        Difficulty.easy,
        seed: 302,
      );
      expect(jigsawPuzzle.spec.regions.length, 9);
      expect(jigsawPuzzle.spec.isJigsaw, isTrue);
      expect(isVariantSolved(jigsawPuzzle.solution, jigsawPuzzle.spec), isTrue);
      // 同一区域内重复数字应被判定为冲突。
      final List<int> region = jigsawPuzzle.spec.regions.first;
      final Grid broken = cloneGrid(jigsawPuzzle.solution);
      final int r1 = region[0] ~/ 9;
      final int c1 = region[0] % 9;
      final int r2 = region[1] ~/ 9;
      final int c2 = region[1] % 9;
      broken[r2][c2] = broken[r1][c1];
      expect(variantConstraintsSatisfied(broken, jigsawPuzzle.spec), isFalse);
      final Set<int> conflicts = variantConflictSet(broken, jigsawPuzzle.spec);
      expect(conflicts, contains(region[0]));
      expect(conflicts, contains(region[1]));
      expect(isVariantSolved(broken, jigsawPuzzle.spec), isFalse);
    });

    test('混合数独叠加四类规则且难度成倍增加', () {
      final List<VariantPuzzle> puzzles = <VariantPuzzle>[
        for (final Difficulty difficulty in Difficulty.all)
          generateVariantPuzzle(
            SudokuVariant.mixed,
            difficulty,
            seed: 700 + difficulty.index,
          ),
      ];
      int previousClues = 999;
      for (final VariantPuzzle puzzle in puzzles) {
        final VariantSpec spec = puzzle.spec;
        expect(spec.variant, SudokuVariant.mixed);
        expect(spec.cages, isNotEmpty);
        expect(spec.thermos, isNotEmpty);
        expect(spec.arrows, isNotEmpty);
        expect(spec.isAntiKnight, isTrue);
        // 笼覆盖全部 81 格。
        final Set<int> covered = <int>{
          for (final Cage cage in spec.cages) ...cage.cells,
        };
        expect(covered.length, 81);
        // 难度提升时提示数不增加。
        expect(puzzle.clues, lessThanOrEqualTo(previousClues));
        previousClues = puzzle.clues;
        // 完整解满足全部叠加规则，题面唯一解。
        expect(isVariantSolved(puzzle.solution, spec), isTrue);
        expect(variantConflictSet(puzzle.solution, spec), isEmpty);
        expect(countVariantSolutions(puzzle.puzzle, spec), 1);
      }
      // 与单一规则变体相比，简单难度提示数明显更少。
      final VariantPuzzle single = generateVariantPuzzle(
        SudokuVariant.killer,
        Difficulty.easy,
        seed: 900,
      );
      expect(puzzles.first.clues, lessThan(single.clues));
    });

    test('三明治边界求和与基础规则校验', () {
      expect(betweenSum(<int>[1, 9, 2, 3, 4, 5, 6, 7, 8]), 0);
      expect(betweenSum(<int>[2, 3, 1, 4, 5, 9, 6, 7, 8]), 9);
      expect(betweenSum(<int>[9, 1, 2, 3, 4, 5, 6, 7, 8]), 0);
      expect(
        isVariantSolved(
          sampleVariantState().solution,
          sampleVariantState().spec!,
        ),
        isTrue,
      );
    });
  });

  group('变体数据与控制器', () {
    test('AppData 记录变体通关、最佳用时并持久化', () {
      final GameState state = sampleVariantState();
      AppData data = AppData.initial();
      expect(data.savedVariantGame(SudokuVariant.killer), isNull);
      data = data.withVariantGame(SudokuVariant.killer, state);
      expect(data.savedVariantGame(SudokuVariant.killer), isNotNull);
      expect(data.savedGame(GridSize.nine), isNull);

      final WinResult first = data.recordVariantWin(
        variant: SudokuVariant.killer,
        difficulty: Difficulty.easy,
        seconds: 90,
        at: DateTime(2025, 1, 2, 3, 4),
      );
      expect(first.isNewBest, isTrue);
      expect(first.newlyUnlocked, isNull);
      expect(first.data.variantWinsOf(SudokuVariant.killer), 1);
      expect(first.data.totalWins, 1);
      expect(
        first.data.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        90,
      );
      expect(first.data.savedVariantGame(SudokuVariant.killer), isNull);
      expect(first.data.recent.first.variant, SudokuVariant.killer);
      expect(first.data.recent.first.size, GridSize.nine);
      expect(first.data.recent.first.seconds, 90);

      final WinResult slower = first.data.recordVariantWin(
        variant: SudokuVariant.killer,
        difficulty: Difficulty.easy,
        seconds: 120,
      );
      expect(slower.isNewBest, isFalse);
      expect(slower.data.variantWinsOf(SudokuVariant.killer), 2);
      expect(
        slower.data.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        90,
      );

      final WinResult faster = slower.data.recordVariantWin(
        variant: SudokuVariant.killer,
        difficulty: Difficulty.easy,
        seconds: 45,
      );
      expect(faster.isNewBest, isTrue);
      expect(
        faster.data.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        45,
      );

      final AppData restored = AppData.fromJson(
        jsonDecode(jsonEncode(faster.data.toJson())),
        fallbackLanguage: AppLanguage.zhHans,
      );
      expect(restored.variantWinsOf(SudokuVariant.killer), 3);
      expect(
        restored.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        45,
      );
      expect(restored.recent.length, 3);
      expect(restored.recent.first.variant, SudokuVariant.killer);
      expect(restored.variantWinsOf(SudokuVariant.arrow), 0);
      expect(
        restored.variantBestTime(SudokuVariant.arrow, Difficulty.easy),
        isNull,
      );

      final AppData withSaved = restored.withVariantGame(
        SudokuVariant.killer,
        state,
      );
      final AppData cleared = withSaved.clearBestTimes();
      expect(cleared.variantWinsOf(SudokuVariant.killer), 3);
      expect(
        cleared.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        isNull,
      );
      expect(cleared.recent, isEmpty);
      expect(cleared.savedVariantGame(SudokuVariant.killer), isNotNull);

      final AppData reset = cleared.resetProgress();
      expect(reset.variantWinsOf(SudokuVariant.killer), 0);
      expect(
        reset.variantBestTime(SudokuVariant.killer, Difficulty.easy),
        isNull,
      );
      expect(reset.savedVariantGame(SudokuVariant.killer), isNull);
      expect(reset.totalWins, 0);
    });

    test('SettingsController 分开保存经典与变体存档', () async {
      final SettingsController controller = testController();
      final GameState variantState = sampleVariantState();
      await controller.saveGame(variantState);
      expect(controller.savedVariantGame(SudokuVariant.killer), isNotNull);
      expect(controller.savedGame(GridSize.nine), isNull);

      await controller.clearVariantGame(SudokuVariant.killer);
      expect(controller.savedVariantGame(SudokuVariant.killer), isNull);

      final GameState classicState = sampleState();
      await controller.saveGame(classicState);
      expect(controller.savedGame(GridSize.four), isNotNull);
      expect(controller.savedVariantGame(SudokuVariant.killer), isNull);
    });

    test('GameController 变体通关计入变体纪录并保留变体信息', () async {
      final MemoryStore store = MemoryStore();
      final SettingsController settings = testController(store: store);
      final GameController game = GameController(
        settings: settings,
        initialState: sampleVariantState(),
      );
      addTearDown(game.dispose);

      expect(game.variant, SudokuVariant.killer);
      expect(game.bestTime, isNull);
      game.setDifficulty(Difficulty.hard);
      expect(game.variant, SudokuVariant.killer);
      expect(game.state.spec, isNotNull);
      expect(game.state.spec!.cages, isNotEmpty);
      expect(game.difficulty, Difficulty.hard);

      final int digit = game.state.solution[8][8];
      final int elapsed = game.elapsed;
      await game.enterDigit(8, 8, digit);
      expect(game.solved, isTrue);
      expect(game.winResult, isNotNull);
      expect(settings.variantWinsOf(SudokuVariant.killer), 1);
      expect(
        settings.variantBestTime(SudokuVariant.killer, Difficulty.hard),
        elapsed,
      );
      expect(settings.savedVariantGame(SudokuVariant.killer), isNull);
      expect(settings.data.recent.first.variant, SudokuVariant.killer);
      expect(settings.data.recent.first.difficulty, Difficulty.hard);
      expect(settings.winsOf(GridSize.nine), 0); // 不影响经典胜场

      final SettingsController reloaded = await SettingsController.load(
        store: store,
        systemLanguage: AppLanguage.zhHans,
      );
      expect(reloaded.variantWinsOf(SudokuVariant.killer), 1);
      expect(
        reloaded.variantBestTime(SudokuVariant.killer, Difficulty.hard),
        elapsed,
      );
      expect(reloaded.data.recent.first.variant, SudokuVariant.killer);
    });
  });
}
