import 'package:flutter_test/flutter_test.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';

import 'test_helpers.dart';

void main() {
  group('SudokuRng', () {
    test('同一种子产生相同序列', () {
      final SudokuRng a = SudokuRng(12345);
      final SudokuRng b = SudokuRng(12345);
      for (int i = 0; i < 20; i++) {
        expect(a.next(), b.next());
      }
      final SudokuRng c = SudokuRng(12346);
      expect(SudokuRng(12345).next(), isNot(c.next()));
    });

    test('nextInt 落在范围内', () {
      final SudokuRng rng = SudokuRng(7);
      for (int i = 0; i < 200; i++) {
        final int v = rng.nextInt(9);
        expect(v, inInclusiveRange(0, 8));
      }
    });
  });

  group('GridSize', () {
    test('尺寸与宫格参数', () {
      expect(GridSize.four.size, 4);
      expect(GridSize.four.boxRows, 2);
      expect(GridSize.four.boxCols, 2);
      expect(GridSize.six.size, 6);
      expect(GridSize.six.boxRows, 2);
      expect(GridSize.six.boxCols, 3);
      expect(GridSize.nine.size, 9);
      expect(GridSize.nine.boxRows, 3);
      expect(GridSize.nine.boxCols, 3);
      expect(GridSize.all.length, 3);
    });

    test('next / previous 链条', () {
      expect(GridSize.four.previous, isNull);
      expect(GridSize.four.next, GridSize.six);
      expect(GridSize.six.next, GridSize.nine);
      expect(GridSize.nine.next, isNull);
      expect(GridSize.nine.previous, GridSize.six);
    });

    test('fromSize / fromCode 容错', () {
      expect(GridSize.fromSize(4), GridSize.four);
      expect(GridSize.fromSize(6), GridSize.six);
      expect(GridSize.fromSize(9), GridSize.nine);
      expect(GridSize.fromSize(5), isNull);
      expect(GridSize.fromCode('4'), GridSize.four);
      expect(GridSize.fromCode('6'), GridSize.six);
      expect(GridSize.fromCode('grid6'), isNull);
      expect(GridSize.fromCode('9'), GridSize.nine);
      expect(GridSize.fromCode('abc'), isNull);
      expect(GridSize.fromCode(null), isNull);
    });
  });

  group('基础规则', () {
    test('emptyGrid / emptyNotes / cloneGrid', () {
      final Grid grid = emptyGrid(GridSize.four);
      expect(grid.length, 4);
      expect(
        grid.every((List<int> row) => row.every((int v) => v == 0)),
        isTrue,
      );
      final Grid clone = cloneGrid(sampleSolution4);
      expect(clone, sampleSolution4);
      clone[0][0] = 9;
      expect(sampleSolution4[0][0], 1);
    });

    test('canPlace 检查行 / 列 / 宫', () {
      final Grid grid = emptyGrid(GridSize.four);
      expect(canPlace(grid, 0, 0, 1), isTrue);
      grid[0][1] = 1;
      expect(canPlace(grid, 0, 0, 1), isFalse, reason: '同行冲突');
      grid[0][1] = 2;
      grid[1][0] = 1;
      expect(canPlace(grid, 0, 0, 1), isFalse, reason: '同列冲突');
      grid[1][0] = 3;
      grid[1][1] = 1;
      expect(canPlace(grid, 0, 0, 1), isFalse, reason: '同宫冲突');
      expect(canPlace(grid, 0, 0, 5), isFalse);
      expect(canPlace(grid, 0, 0, 0), isFalse);
      expect(canPlace(grid, 4, 0, 1), isFalse);
    });

    test('isValidSolution / isSolvedGrid', () {
      expect(isValidSolution(sampleSolution4), isTrue);
      expect(isValidSolution(emptyGrid(GridSize.four)), isFalse);
      final Grid broken = cloneGrid(sampleSolution4);
      broken[0][1] = broken[0][0];
      expect(isValidSolution(broken), isFalse);
      expect(isValidSolution(emptyGrid(GridSize.nine)), isFalse);
      expect(isSolvedGrid(sampleSolution4), isTrue);
    });

    test('generateSolution 各尺寸均为合法完整解且可复现', () {
      for (final GridSize size in GridSize.all) {
        final Grid a = generateSolution(size, SudokuRng(42));
        final Grid b = generateSolution(size, SudokuRng(42));
        expect(isValidSolution(a), isTrue, reason: '${size.size}×${size.size}');
        expect(a, b);
      }
    });

    test('countSolutions 识别唯一解与多解', () {
      expect(countSolutions(sampleSolution4), 1);
      expect(countSolutions(emptyGrid(GridSize.four), limit: 2), 2);
      final Grid withoutOne = cloneGrid(sampleSolution4);
      withoutOne[0][0] = 0;
      expect(countSolutions(withoutOne), 1);
      final Grid wrong = cloneGrid(sampleSolution4);
      wrong[0][0] = 2;
      wrong[0][1] = 1;
      // 行内仍为 1..4，但列冲突，无解。
      expect(countSolutions(wrong), 0);
    });
  });

  group('题目生成', () {
    test('4×4 各难度唯一解且提示数达标', () {
      for (final Difficulty difficulty in Difficulty.all) {
        final Puzzle puzzle = generatePuzzle(
          difficulty,
          size: GridSize.four,
          seed: 100 + difficulty.index,
        );
        expect(isValidSolution(puzzle.solution), isTrue);
        expect(
          puzzle.clues,
          greaterThanOrEqualTo(targetClues(GridSize.four, difficulty)),
        );
        expect(countSolutions(puzzle.puzzle), 1);
        for (int r = 0; r < 4; r++) {
          for (int c = 0; c < 4; c++) {
            if (puzzle.puzzle[r][c] != 0) {
              expect(puzzle.puzzle[r][c], puzzle.solution[r][c]);
            }
          }
        }
      }
    });

    test('6×6 各难度唯一解', () {
      for (final Difficulty difficulty in Difficulty.all) {
        final Puzzle puzzle = generatePuzzle(
          difficulty,
          size: GridSize.six,
          seed: 200 + difficulty.index,
        );
        expect(isValidSolution(puzzle.solution), isTrue);
        expect(
          puzzle.clues,
          greaterThanOrEqualTo(targetClues(GridSize.six, difficulty)),
        );
        expect(countSolutions(puzzle.puzzle), 1);
      }
    });

    test('9×9 简单难度可生成唯一解', () {
      final Puzzle puzzle = generatePuzzle(
        Difficulty.easy,
        size: GridSize.nine,
        seed: 301,
      );
      expect(isValidSolution(puzzle.solution), isTrue);
      expect(
        puzzle.clues,
        greaterThanOrEqualTo(targetClues(GridSize.nine, Difficulty.easy)),
      );
      expect(countSolutions(puzzle.puzzle), 1);
    });

    test('同一种子生成完全一致的题目', () {
      final Puzzle a = generatePuzzle(
        Difficulty.easy,
        size: GridSize.four,
        seed: 55,
      );
      final Puzzle b = generatePuzzle(
        Difficulty.easy,
        size: GridSize.four,
        seed: 55,
      );
      expect(a.puzzle, b.puzzle);
      expect(a.solution, b.solution);
      expect(a.clues, b.clues);
      expect(a.seed, 55);
    });
  });

  group('GameState 操作', () {
    test('createState 字段正确', () {
      final GameState state = sampleState();
      expect(state.size, GridSize.four);
      expect(state.grid, samplePuzzle4);
      expect(state.puzzle, samplePuzzle4);
      expect(state.solution, sampleSolution4);
      expect(state.elapsed, 0);
      expect(state.solved, isFalse);
      expect(
        state.notes.every((List<int> row) => row.every((int v) => v == 0)),
        isTrue,
      );
    });

    test('isGiven / fillCell', () {
      final GameState state = sampleState();
      expect(isGiven(state, 0, 0), isTrue);
      expect(isGiven(state, 0, 1), isFalse);
      // 题面格不可修改
      expect(identical(fillCell(state, 0, 0, 2), state), isTrue);
      // 相同值不生成新状态
      final GameState filled = fillCell(state, 0, 1, 2);
      expect(filled.grid[0][1], 2);
      expect(identical(fillCell(filled, 0, 1, 2), filled), isTrue);
      // 越界值忽略
      expect(identical(fillCell(state, 0, 1, 5), state), isTrue);
      // 填错数字仍允许放置（交由冲突高亮提示），但不算解开
      final GameState wrong = fillCell(state, 0, 1, 3);
      expect(wrong.grid[0][1], 3);
      expect(wrong.solved, isFalse);
    });

    test('fillCell 清理本格与同侪候选数', () {
      GameState state = sampleState();
      state = toggleNote(state, 0, 1, 2);
      state = toggleNote(state, 0, 1, 3);
      state = toggleNote(state, 0, 2, 2);
      state = toggleNote(state, 1, 0, 2);
      state = toggleNote(state, 3, 3, 2); // (3,3) 是题面格，不能加候选
      expect(noteValues(state.notes[0][1], GridSize.four), <int>[2, 3]);
      expect(state.notes[3][3], 0);
      final GameState filled = fillCell(state, 0, 1, 2);
      expect(filled.notes[0][1], 0);
      expect(noteValues(filled.notes[0][2], GridSize.four), isEmpty);
      expect(noteValues(filled.notes[1][0], GridSize.four), isEmpty);
    });

    test('toggleNote / eraseCell / clearCellNotes', () {
      GameState state = sampleState();
      state = toggleNote(state, 0, 1, 2);
      state = toggleNote(state, 0, 1, 3);
      expect(noteValues(state.notes[0][1], GridSize.four), <int>[2, 3]);
      state = toggleNote(state, 0, 1, 2);
      expect(noteValues(state.notes[0][1], GridSize.four), <int>[3]);
      // 题面格候选无效
      expect(identical(toggleNote(state, 0, 0, 1), state), isTrue);
      // 填数字会清空本格候选；擦除只清数字
      state = toggleNote(state, 1, 0, 4);
      state = fillCell(state, 1, 0, 3);
      expect(state.grid[1][0], 3);
      expect(state.notes[1][0], 0);
      final GameState erased = eraseCell(state, 1, 0);
      expect(erased.grid[1][0], 0);
      expect(erased.notes[1][0], 0);
      // 擦除题面格无效
      expect(identical(eraseCell(erased, 0, 0), erased), isTrue);
      // 清空候选
      final GameState withNote = toggleNote(erased, 1, 0, 4);
      expect(noteValues(withNote.notes[1][0], GridSize.four), <int>[4]);
      final GameState cleared = clearCellNotes(withNote, 1, 0);
      expect(cleared.notes[1][0], 0);
      expect(identical(clearCellNotes(cleared, 1, 0), cleared), isTrue);
    });

    test('conflictSet 标记行 / 列 / 宫重复', () {
      final GameState state = sampleState();
      // 初始题面合法，无冲突
      expect(conflictSet(state.grid), isEmpty);
      // 在 (0,1) 填入行内已有的 1 -> 与 (0,0) 同行冲突，也与宫内的 (0,0) 冲突
      GameState bad = fillCell(state, 0, 1, 1);
      Set<int> conflicts = conflictSet(bad.grid);
      expect(conflicts, contains(0 * 4 + 0));
      expect(conflicts, contains(0 * 4 + 1));
      // 列冲突 (1,0)=3 与 (3,3)? 用 (1,0) 填 4 与 (3,0)=4 同列
      bad = fillCell(state, 1, 0, 4);
      conflicts = conflictSet(bad.grid);
      expect(conflicts, contains(1 * 4 + 0));
      expect(conflicts, contains(3 * 4 + 0));
      // 宫内冲突：(0,2) 填 2 与 (1,3)=2 同处右上宫，且不同行 / 列
      bad = fillCell(state, 0, 2, 2);
      conflicts = conflictSet(bad.grid);
      expect(conflicts, contains(0 * 4 + 2));
      expect(conflicts, contains(1 * 4 + 3));
    });

    test('peerIndices 不含自身', () {
      final List<int> peers = peerIndices(0, 0, GridSize.four);
      expect(peers, isNot(contains(0)));
      expect(peers, contains(0 * 4 + 1));
      expect(peers, contains(1 * 4 + 0));
      expect(peers, contains(1 * 4 + 1));
      expect(peers.length, 7);
    });

    test('hintCell 填入正确解的数字', () {
      GameState state = sampleState();
      final HintResult result = hintCell(state, rng: SudokuRng(1));
      expect(result.cell, isNotNull);
      final (int r, int c) = result.cell!;
      expect(result.state.grid[r][c], sampleSolution4[r][c]);
      expect(result.state.solved, isFalse);
      // 提示也能完成最后一格
      final GameState near = sampleState(board: nearCompletePuzzle4);
      final HintResult last = hintCell(near);
      expect(last.cell, (3, 2));
      expect(last.state.grid[3][2], 2);
      expect(last.state.solved, isTrue);
      // 已解开后没有提示
      expect(hintCell(last.state).cell, isNull);
      // 无空格但未标记 solved 的情况
      final GameState fullUnsolved = near.copyWith(
        grid: cloneGrid(sampleSolution4),
      );
      expect(hintCell(fullUnsolved).cell, isNull);
    });

    test('emptyCount / countValue / hasPlayerProgress', () {
      final GameState state = sampleState();
      expect(emptyCount(state), 7);
      expect(countValue(state.grid, 4), 4);
      expect(countValue(state.grid, 2), 1);
      expect(hasPlayerProgress(state), isFalse);
      final GameState filled = fillCell(state, 0, 1, 2);
      expect(emptyCount(filled), 6);
      expect(hasPlayerProgress(filled), isTrue);
      final GameState noted = toggleNote(state, 0, 1, 2);
      expect(hasPlayerProgress(noted), isTrue);
      // 重开回到初始不算有进度
      final GameState reset = resetState(filled);
      expect(hasPlayerProgress(reset), isFalse);
      expect(emptyCount(reset), 7);
      expect(reset.elapsed, 0);
      expect(
        reset.notes.every((List<int> row) => row.every((int v) => v == 0)),
        isTrue,
      );
    });
  });

  group('序列化与格式化', () {
    test('GameState toJson / normalizeState 往返', () {
      GameState state = sampleState();
      state = fillCell(state, 0, 1, 2);
      state = toggleNote(state, 0, 2, 3);
      final Map<String, Object?> json = state.toJson();
      final GameState? restored = normalizeState(json);
      expect(restored, isNotNull);
      expect(restored!.size, state.size);
      expect(restored.puzzle, state.puzzle);
      expect(restored.solution, state.solution);
      expect(restored.grid, state.grid);
      expect(restored.notes, state.notes);
      expect(restored.elapsed, state.elapsed);
      expect(restored.solved, state.solved);
    });

    test('normalizeState 兼容旧存档与非法数据', () {
      final Map<String, Object?> legacy = <String, Object?>{
        'puzzle': samplePuzzle4,
        'solution': sampleSolution4,
        'grid': samplePuzzle4,
        'notes': emptyNotes(GridSize.four),
      };
      final GameState? inferred = normalizeState(legacy);
      expect(inferred, isNotNull);
      expect(inferred!.size, GridSize.four);
      expect(inferred.difficulty, kDefaultDifficulty);

      expect(normalizeState(null), isNull);
      expect(normalizeState(<String, Object?>{}), isNull);
      expect(normalizeState('oops'), isNull);
      expect(
        normalizeState(<String, Object?>{'size': 4, 'puzzle': <Object?>[]}),
        isNull,
      );
      final Map<String, Object?> badNotes = <String, Object?>{
        'size': 4,
        'puzzle': samplePuzzle4,
        'solution': sampleSolution4,
        'grid': samplePuzzle4,
        'notes': <List<int>>[
          <int>[1 << 4, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
          <int>[0, 0, 0, 0],
        ],
      };
      expect(normalizeState(badNotes), isNull);
      final Map<String, Object?> badGrid = Map<String, Object?>.of(legacy)
        ..['grid'] = <List<int>>[
          <int>[1, 0, 0, 4],
          <int>[0, 4, 0, 2],
          <int>[0, 1, 4, 0],
          <int>[4, 3, 0, 1],
        ]
        ..['puzzle'] = <List<int>>[
          <int>[1, 0, 0, 4],
          <int>[0, 4, 0, 2],
          <int>[0, 1, 4, 0],
          <int>[4, 3, 0, 99],
        ];
      expect(normalizeState(badGrid), isNull);
    });

    test('formatTime / formatBest', () {
      expect(formatTime(0), '00:00');
      expect(formatTime(9), '00:09');
      expect(formatTime(65), '01:05');
      expect(formatTime(3599), '59:59');
      expect(formatTime(3600), '1:00:00');
      expect(formatTime(3725), '1:02:05');
      expect(formatTime(-5), '00:00');
      expect(formatBest(null), '--:--');
      expect(formatBest(0), '00:00');
      expect(formatBest(90), '01:30');
    });
  });
}
