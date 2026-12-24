import 'package:magic_sudoku/services/settings_store.dart';
import 'package:magic_sudoku/state/app_data.dart';
import 'package:magic_sudoku/state/settings_controller.dart';
import 'package:magic_sudoku/sudoku/sudoku_data.dart';
import 'package:magic_sudoku/sudoku/sudoku_logic.dart';

/// 测试用内存存储。
class MemoryStore implements SettingsStore {
  MemoryStore([this.contents]);

  String? contents;
  int writes = 0;
  bool cleared = false;

  @override
  Future<String?> read() async => contents;

  @override
  Future<void> write(String data) async {
    contents = data;
    writes++;
  }

  @override
  Future<void> clear() async {
    contents = null;
    cleared = true;
  }
}

/// 4×4 完整解。
const List<List<int>> sampleSolution4 = <List<int>>[
  <int>[1, 2, 3, 4],
  <int>[3, 4, 1, 2],
  <int>[2, 1, 4, 3],
  <int>[4, 3, 2, 1],
];

/// 有几处空格的 4×4 题面。
const List<List<int>> samplePuzzle4 = <List<int>>[
  <int>[1, 0, 0, 4],
  <int>[0, 4, 0, 2],
  <int>[0, 1, 4, 0],
  <int>[4, 3, 0, 1],
];

/// 只差 (3, 2) 一格就完成的 4×4 题面（用于通关测试）。
const List<List<int>> nearCompletePuzzle4 = <List<int>>[
  <int>[1, 2, 3, 4],
  <int>[3, 4, 1, 2],
  <int>[2, 1, 4, 3],
  <int>[4, 3, 0, 1],
];

Puzzle samplePuzzle({
  List<List<int>> board = samplePuzzle4,
  GridSize size = GridSize.four,
  Difficulty difficulty = Difficulty.easy,
}) {
  int clues = 0;
  for (final List<int> row in board) {
    for (final int v in row) {
      if (v != 0) clues++;
    }
  }
  return Puzzle(
    size: size,
    puzzle: board,
    solution: sampleSolution4,
    clues: clues,
    difficulty: difficulty,
    seed: 1,
  );
}

GameState sampleState({
  List<List<int>> board = samplePuzzle4,
  Difficulty difficulty = Difficulty.easy,
}) => createState(samplePuzzle(board: board, difficulty: difficulty));

/// 构造一个不展示欢迎弹窗、可按需注入存档与纪录的控制器。
SettingsController testController({
  SettingsStore? store,
  Map<GridSize, int>? wins,
  Map<GridSize, GameState>? games,
  bool welcomed = true,
  List<RecentRecord>? recent,
  Difficulty? defaultDifficulty,
}) {
  final AppData data = AppData.initial().copyWith(
    welcomed: welcomed,
    wins: wins,
    games: games,
    recent: recent,
    defaultDifficulty: defaultDifficulty,
  );
  return SettingsController(initialData: data, store: store);
}
