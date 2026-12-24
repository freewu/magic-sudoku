/// 数独核心逻辑：题目生成、规则校验、对局状态与序列化。
///
/// 全部为纯函数（除随机数与时间格式化外），不依赖 Flutter，便于单元测试。
/// 题目生成采用「随机回溯生成完整解 + 中心对称挖空 + 唯一解校验」，
/// 与 magic-tools 的数独实现保持一致，支持 4×4 / 6×6 / 9×9。
library;

import 'dart:math' as math;

import 'sudoku_data.dart';

/// 数字网格：0 表示空格，1..size 表示数字。
typedef Grid = List<List<int>>;

/// 1..size 的数字列表（升序）。
List<int> allDigits(GridSize size) =>
    List<int>.generate(size.size, (int i) => i + 1);

/// mulberry32 伪随机数生成器：同一种子生成同一套题目，便于复现与测试。
class SudokuRng {
  SudokuRng(int seed) : _a = seed & 0xffffffff;

  int _a;

  /// 模拟 JavaScript `Math.imul`：32 位有符号整数乘法取低 32 位。
  static int _imul(int a, int b) {
    final int aLo = a & 0xffff;
    final int aHi = (a >>> 16) & 0xffff;
    final int bLo = b & 0xffff;
    final int bHi = (b >>> 16) & 0xffff;
    final int lo = aLo * bLo;
    final int mid = ((aHi * bLo) + (aLo * bHi)) & 0xffff;
    return (lo + (mid << 16)) & 0xffffffff;
  }

  /// 返回 [0, 1) 区间的伪随机浮点数。
  double next() {
    _a = (_a + 0x6d2b79f5) & 0xffffffff;
    int t = _a;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = (t ^ ((t + _imul(t ^ (t >>> 7), t | 61)) & 0xffffffff)) & 0xffffffff;
    return ((t ^ (t >>> 14)) & 0xffffffff) / 4294967296;
  }

  /// 返回 [0, max) 区间的随机整数。
  int nextInt(int max) => (next() * max).floor();
}

/// 生成一个随机种子。
int randomSeed() => math.Random().nextInt(0xffffffff);

// ==================== 网格基础 ====================

/// 空网格。
Grid emptyGrid(GridSize size) =>
    List<List<int>>.generate(size.size, (_) => List<int>.filled(size.size, 0));

/// 深拷贝网格。
Grid cloneGrid(Grid grid) => <List<int>>[
  for (final List<int> row in grid) List<int>.of(row),
];

/// 空候选数表（每格一个位掩码）。
Grid emptyNotes(GridSize size) => emptyGrid(size);

/// 1..size 的洗牌数组。
List<int> shuffledValues(GridSize size, SudokuRng rng) {
  final List<int> arr = allDigits(size);
  for (int i = arr.length - 1; i > 0; i--) {
    final int j = rng.nextInt(i + 1);
    final int tmp = arr[i];
    arr[i] = arr[j];
    arr[j] = tmp;
  }
  return arr;
}

/// (r, c) 放 v 是否合法：同行 / 同列 / 同宫都不重复。
bool canPlace(Grid grid, int r, int c, int v, [GridSize? size]) {
  final GridSize? resolved = size ?? GridSize.fromSize(grid.length);
  if (resolved == null || v < 1 || v > resolved.size) return false;
  final int n = resolved.size;
  if (r < 0 || r >= n || c < 0 || c >= n) return false;
  for (int i = 0; i < n; i++) {
    if (grid[r][i] == v || grid[i][c] == v) return false;
  }
  final int r0 = (r ~/ resolved.boxRows) * resolved.boxRows;
  final int c0 = (c ~/ resolved.boxCols) * resolved.boxCols;
  for (int i = 0; i < resolved.boxRows; i++) {
    for (int j = 0; j < resolved.boxCols; j++) {
      if (grid[r0 + i][c0 + j] == v) return false;
    }
  }
  return true;
}

/// 完整解校验：每行 / 每列 / 每宫都是 1..size 的一个排列。
bool isValidSolution(Grid grid) {
  final GridSize? size = GridSize.fromSize(grid.length);
  if (size == null) return false;
  final int n = size.size;
  for (final List<int> row in grid) {
    if (row.length != n) return false;
  }
  bool isPermutation(Iterable<int> values) {
    final List<bool> seen = List<bool>.filled(n + 1, false);
    int count = 0;
    for (final int v in values) {
      if (v < 1 || v > n || seen[v]) return false;
      seen[v] = true;
      count++;
    }
    return count == n;
  }

  for (int r = 0; r < n; r++) {
    if (!isPermutation(grid[r])) return false;
  }
  for (int c = 0; c < n; c++) {
    if (!isPermutation(<int>[for (int r = 0; r < n; r++) grid[r][c]])) {
      return false;
    }
  }
  for (int r0 = 0; r0 < n; r0 += size.boxRows) {
    for (int c0 = 0; c0 < n; c0 += size.boxCols) {
      final List<int> box = <int>[];
      for (int i = 0; i < size.boxRows; i++) {
        for (int j = 0; j < size.boxCols; j++) {
          box.add(grid[r0 + i][c0 + j]);
        }
      }
      if (!isPermutation(box)) return false;
    }
  }
  return true;
}

/// 棋盘是否完成：全部填满且各行 / 列 / 宫无冲突。
bool isSolvedGrid(Grid grid) {
  for (final List<int> row in grid) {
    if (row.any((int v) => v == 0)) return false;
  }
  return isValidSolution(grid);
}

// ==================== 生成 ====================

/// 随机回溯生成一个完整解。
Grid generateSolution(GridSize size, SudokuRng rng) {
  final Grid grid = emptyGrid(size);
  bool fill() {
    for (int r = 0; r < size.size; r++) {
      for (int c = 0; c < size.size; c++) {
        if (grid[r][c] != 0) continue;
        for (final int v in shuffledValues(size, rng)) {
          if (!canPlace(grid, r, c, v, size)) continue;
          grid[r][c] = v;
          if (fill()) return true;
          grid[r][c] = 0;
        }
        return false; // 1..size 都放不下 -> 回溯
      }
    }
    return true;
  }

  fill();
  return grid;
}

/// 解的个数（最多数到 [limit] 个即返回，用于唯一解判定）。
int countSolutions(Grid grid, {int limit = 2}) {
  final Grid g = cloneGrid(grid);
  final GridSize? size = GridSize.fromSize(g.length);
  if (size == null) return 0;
  final int n = size.size;
  for (final List<int> row in g) {
    if (row.length != n) return 0;
  }
  // 先校验题面本身合法，避免把已有冲突当作可解。
  for (int r = 0; r < n; r++) {
    for (int c = 0; c < n; c++) {
      final int v = g[r][c];
      if (v == 0) continue;
      if (v < 1 || v > n) return 0;
      g[r][c] = 0;
      final bool ok = canPlace(g, r, c, v, size);
      g[r][c] = v;
      if (!ok) return 0;
    }
  }
  int found = 0;
  // 返回 true 表示已达 limit，提前结束。
  bool walk() {
    int r = -1;
    int c = -1;
    for (int i = 0; i < n && r < 0; i++) {
      for (int j = 0; j < n; j++) {
        if (g[i][j] == 0) {
          r = i;
          c = j;
          break;
        }
      }
    }
    if (r < 0) {
      found++;
      return found >= limit;
    }
    for (int v = 1; v <= n; v++) {
      if (!canPlace(g, r, c, v, size)) continue;
      g[r][c] = v;
      final bool stop = walk();
      g[r][c] = 0;
      if (stop) return true;
    }
    return false;
  }

  walk();
  return found;
}

/// 全部格子坐标（洗牌后）。
List<(int, int)> _shuffledCells(GridSize size, SudokuRng rng) {
  final List<(int, int)> cells = <(int, int)>[];
  for (int r = 0; r < size.size; r++) {
    for (int c = 0; c < size.size; c++) {
      cells.add((r, c));
    }
  }
  for (int i = cells.length - 1; i > 0; i--) {
    final int j = rng.nextInt(i + 1);
    final (int, int) tmp = cells[i];
    cells[i] = cells[j];
    cells[j] = tmp;
  }
  return cells;
}

/// 挖空结果：题面与剩余提示数。
class DigResult {
  const DigResult({required this.puzzle, required this.clues});

  final Grid puzzle;
  final int clues;
}

/// 挖空：从完整解出发逐格尝试挖去（优先中心对称成对挖，版面更美观），
/// 每次挖空后校验仍是唯一解才保留；提示数降到 [target] 即停止。
DigResult digHoles(Grid solution, int target, SudokuRng rng) {
  final GridSize size = GridSize.fromSize(solution.length)!;
  final Grid puzzle = cloneGrid(solution);
  int clues = size.size * size.size;
  for (final (int r, int c) in _shuffledCells(size, rng)) {
    if (clues <= target) break;
    if (puzzle[r][c] == 0) continue;
    final int sr = size.size - 1 - r;
    final int sc = size.size - 1 - c;
    final bool pair =
        (sr != r || sc != c) && puzzle[sr][sc] != 0 && clues - 2 >= target;
    final List<(int, int, int)> backup = <(int, int, int)>[
      (r, c, puzzle[r][c]),
    ];
    puzzle[r][c] = 0;
    if (pair) {
      backup.add((sr, sc, puzzle[sr][sc]));
      puzzle[sr][sc] = 0;
    }
    if (countSolutions(puzzle, limit: 2) == 1) {
      clues -= backup.length;
      continue;
    }
    for (final (int br, int bc, int bv) in backup) {
      puzzle[br][bc] = bv; // 破坏唯一解 -> 回滚
    }
  }
  return DigResult(puzzle: puzzle, clues: clues);
}

/// 一道数独题：规格、题面、完整解、提示数与难度。
class Puzzle {
  const Puzzle({
    required this.size,
    required this.puzzle,
    required this.solution,
    required this.clues,
    required this.difficulty,
    required this.seed,
  });

  final GridSize size;
  final Grid puzzle;
  final Grid solution;
  final int clues;
  final Difficulty difficulty;
  final int seed;
}

/// 生成一道指定棋盘规格与难度的唯一解数独题。
Puzzle generatePuzzle(
  Difficulty difficulty, {
  GridSize size = GridSize.nine,
  int? seed,
}) {
  final int actualSeed = seed ?? randomSeed();
  final SudokuRng rng = SudokuRng(actualSeed);
  final int target = targetClues(size, difficulty);
  final Grid solution = generateSolution(size, rng);
  final DigResult dug = digHoles(solution, target, rng);
  return Puzzle(
    size: size,
    puzzle: dug.puzzle,
    solution: solution,
    clues: dug.clues,
    difficulty: difficulty,
    seed: actualSeed,
  );
}

// ==================== 对局状态 ====================

/// 一局数独的完整状态（不可变值对象，修改操作返回新实例）。
class GameState {
  GameState({
    required this.size,
    required this.puzzle,
    required this.solution,
    required this.grid,
    required this.notes,
    required this.difficulty,
    required this.elapsed,
    required this.solved,
  });

  /// 棋盘规格：4 / 6 / 9。
  final GridSize size;

  /// 原始题面（0 = 玩家可填格）。
  final Grid puzzle;

  /// 完整解。
  final Grid solution;

  /// 当前填入的数字（含题面）。
  final Grid grid;

  /// 每格候选数位掩码（bit(v-1)）。
  final Grid notes;

  /// 难度。
  final Difficulty difficulty;

  /// 已用秒数。
  final int elapsed;

  /// 是否已完成。
  final bool solved;

  GameState copyWith({Grid? grid, Grid? notes, int? elapsed, bool? solved}) {
    return GameState(
      size: size,
      puzzle: puzzle,
      solution: solution,
      grid: grid ?? this.grid,
      notes: notes ?? this.notes,
      difficulty: difficulty,
      elapsed: elapsed ?? this.elapsed,
      solved: solved ?? this.solved,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'size': size.size,
    'puzzle': puzzle,
    'solution': solution,
    'grid': grid,
    'notes': notes,
    'difficulty': difficulty.code,
    'elapsed': elapsed,
    'solved': solved,
  };
}

/// 由题目生成初始对局状态。
GameState createState(Puzzle puzzle) {
  return GameState(
    size: puzzle.size,
    puzzle: cloneGrid(puzzle.puzzle),
    solution: cloneGrid(puzzle.solution),
    grid: cloneGrid(puzzle.puzzle),
    notes: emptyNotes(puzzle.size),
    difficulty: puzzle.difficulty,
    elapsed: 0,
    solved: false,
  );
}

/// 是否为题目给定的提示格（不可修改）。
bool isGiven(GameState state, int r, int c) => state.puzzle[r][c] != 0;

/// 候选数掩码 -> 数字数组（升序）。
List<int> noteValues(int mask, GridSize size) {
  final List<int> out = <int>[];
  for (int v = 1; v <= size.size; v++) {
    if ((mask & (1 << (v - 1))) != 0) out.add(v);
  }
  return out;
}

/// 同一行 / 同一列 / 同一宫的其它格子下标（不含自身）。
List<int> peerIndices(int r, int c, GridSize size) {
  final Set<int> out = <int>{};
  final int n = size.size;
  for (int i = 0; i < n; i++) {
    if (i != c) out.add(r * n + i);
    if (i != r) out.add(i * n + c);
  }
  final int r0 = (r ~/ size.boxRows) * size.boxRows;
  final int c0 = (c ~/ size.boxCols) * size.boxCols;
  for (int i = 0; i < size.boxRows; i++) {
    for (int j = 0; j < size.boxCols; j++) {
      final int rr = r0 + i;
      final int cc = c0 + j;
      if (rr != r || cc != c) out.add(rr * n + cc);
    }
  }
  return out.toList();
}

/// 所有冲突格的下标集合（同行 / 同列 / 同宫出现重复数字的格子）。
Set<int> conflictSet(Grid grid) {
  final GridSize? size = GridSize.fromSize(grid.length);
  final Set<int> out = <int>{};
  if (size == null) return out;
  final int n = size.size;

  void mark(List<int> cells) {
    final Map<int, List<int>> seen = <int, List<int>>{};
    for (final int idx in cells) {
      final int r = idx ~/ n;
      final int c = idx % n;
      final int v = grid[r][c];
      if (v == 0) continue;
      seen.putIfAbsent(v, () => <int>[]).add(idx);
    }
    for (final List<int> list in seen.values) {
      if (list.length > 1) out.addAll(list);
    }
  }

  for (int r = 0; r < n; r++) {
    mark(<int>[for (int c = 0; c < n; c++) r * n + c]);
  }
  for (int c = 0; c < n; c++) {
    mark(<int>[for (int r = 0; r < n; r++) r * n + c]);
  }
  for (int r0 = 0; r0 < n; r0 += size.boxRows) {
    for (int c0 = 0; c0 < n; c0 += size.boxCols) {
      final List<int> cells = <int>[];
      for (int i = 0; i < size.boxRows; i++) {
        for (int j = 0; j < size.boxCols; j++) {
          cells.add((r0 + i) * n + c0 + j);
        }
      }
      mark(cells);
    }
  }
  return out;
}

/// 填入数字：题面格忽略；填入时清本格候选数并移除关联格中同一数字的候选。
GameState fillCell(GameState state, int r, int c, int v) {
  if (v < 1 || v > state.size.size) return state;
  if (isGiven(state, r, c)) return state;
  if (state.grid[r][c] == v) return state;
  final Grid grid = cloneGrid(state.grid);
  final Grid notes = cloneGrid(state.notes);
  grid[r][c] = v;
  notes[r][c] = 0;
  final int bit = 1 << (v - 1);
  for (final int idx in peerIndices(r, c, state.size)) {
    final int pr = idx ~/ state.size.size;
    final int pc = idx % state.size.size;
    notes[pr][pc] &= ~bit;
  }
  return state.copyWith(grid: grid, notes: notes, solved: isSolvedGrid(grid));
}

/// 清除本格候选数（题面格 / 已有数字或本无候选则忽略）。
GameState clearCellNotes(GameState state, int r, int c) {
  if (isGiven(state, r, c)) return state;
  if (state.notes[r][c] == 0) return state;
  final Grid notes = cloneGrid(state.notes);
  notes[r][c] = 0;
  return state.copyWith(notes: notes);
}

/// 清除本格填入的数字（题面格 / 已空忽略）；候选数保留。
GameState eraseCell(GameState state, int r, int c) {
  if (isGiven(state, r, c)) return state;
  if (state.grid[r][c] == 0) return state;
  final Grid grid = cloneGrid(state.grid);
  grid[r][c] = 0;
  return state.copyWith(grid: grid, solved: false);
}

/// 切换本格候选数（仅空白且非题面格）。
GameState toggleNote(GameState state, int r, int c, int v) {
  if (v < 1 || v > state.size.size) return state;
  if (isGiven(state, r, c)) return state;
  if (state.grid[r][c] != 0) return state;
  final Grid notes = cloneGrid(state.notes);
  notes[r][c] ^= 1 << (v - 1);
  return state.copyWith(notes: notes);
}

/// 提示结果：新状态与填入的格子坐标。
class HintResult {
  const HintResult(this.state, this.cell);

  final GameState state;
  final (int, int)? cell;
}

/// 提示：从空格中随机挑一个，填入正确解的数字。
///
/// 若没有空格（或已解开）则返回 cell = null。
HintResult hintCell(GameState state, {SudokuRng? rng}) {
  if (state.solved) return HintResult(state, null);
  final List<(int, int)> empties = <(int, int)>[];
  for (int r = 0; r < state.size.size; r++) {
    for (int c = 0; c < state.size.size; c++) {
      if (state.grid[r][c] == 0) empties.add((r, c));
    }
  }
  if (empties.isEmpty) return HintResult(state, null);
  final SudokuRng actual = rng ?? SudokuRng(randomSeed());
  final int pick = math.min(empties.length - 1, actual.nextInt(empties.length));
  final (int r, int c) = empties[pick];
  final int v = state.solution[r][c];
  return HintResult(fillCell(state, r, c, v), (r, c));
}

/// 空格数量。
int emptyCount(GameState state) {
  int n = 0;
  for (final List<int> row in state.grid) {
    for (final int v in row) {
      if (v == 0) n++;
    }
  }
  return n;
}

/// 当前已放置的数字个数（用于按键剩余计数）。
int countValue(Grid grid, int v) {
  int n = 0;
  for (final List<int> row in grid) {
    for (final int x in row) {
      if (x == v) n++;
    }
  }
  return n;
}

/// 当前棋盘相对题面是否已有玩家操作（用于退出 / 重开确认）。
bool hasPlayerProgress(GameState state) {
  for (int r = 0; r < state.size.size; r++) {
    for (int c = 0; c < state.size.size; c++) {
      if (state.grid[r][c] != state.puzzle[r][c]) return true;
      if (state.notes[r][c] != 0) return true;
    }
  }
  return false;
}

// ==================== 校验 / 序列化 ====================

bool _isIntInRange(Object? value, int min, int max) =>
    value is int && value >= min && value <= max;

Grid? _parseGrid(Object? raw, int size) {
  if (raw is! List || raw.length != size) return null;
  final Grid out = <List<int>>[];
  for (final Object? row in raw) {
    if (row is! List || row.length != size) return null;
    final List<int> parsed = <int>[];
    for (final Object? cell in row) {
      if (!_isIntInRange(cell, 0, size)) return null;
      parsed.add(cell as int);
    }
    out.add(parsed);
  }
  return out;
}

Grid? _parseNotes(Object? raw, int size) {
  if (raw is! List || raw.length != size) return null;
  final int maxMask = (1 << size) - 1;
  final Grid out = <List<int>>[];
  for (final Object? row in raw) {
    if (row is! List || row.length != size) return null;
    final List<int> parsed = <int>[];
    for (final Object? cell in row) {
      if (!_isIntInRange(cell, 0, maxMask)) return null;
      parsed.add(cell as int);
    }
    out.add(parsed);
  }
  return out;
}

/// 从 JSON 值恢复合法对局状态（非法返回 null；旧存档缺少 size 时按棋盘尺寸推断）。
GameState? normalizeState(Object? raw) {
  if (raw is! Map) return null;
  final Object? rawSize = raw['size'];
  GridSize? size;
  if (rawSize is int) {
    size = GridSize.fromSize(rawSize);
  } else if (rawSize is String) {
    size = GridSize.fromCode(rawSize);
  }
  if (size == null && raw['puzzle'] is List) {
    final List<Object?> puzzle = raw['puzzle'] as List<Object?>;
    size = GridSize.fromSize(puzzle.length);
  }
  if (size == null) return null;
  final int n = size.size;
  final Grid? puzzle = _parseGrid(raw['puzzle'], n);
  final Grid? solution = _parseGrid(raw['solution'], n);
  final Grid? grid = _parseGrid(raw['grid'], n);
  final Grid? notes = _parseNotes(raw['notes'], n);
  if (puzzle == null || solution == null || grid == null || notes == null) {
    return null;
  }
  final Difficulty difficulty =
      Difficulty.fromCode(raw['difficulty']?.toString()) ?? kDefaultDifficulty;
  final Object? elapsedRaw = raw['elapsed'];
  final int elapsed = elapsedRaw is num && elapsedRaw.isFinite
      ? math.max(0, elapsedRaw.floor())
      : 0;
  return GameState(
    size: size,
    puzzle: cloneGrid(puzzle),
    solution: cloneGrid(solution),
    grid: cloneGrid(grid),
    notes: cloneGrid(notes),
    difficulty: difficulty,
    elapsed: elapsed,
    solved: raw['solved'] == true,
  );
}

/// 恢复对局时的初始状态（去掉玩家填写内容，保留题面 / 解 / 难度）。
GameState resetState(GameState state) {
  return GameState(
    size: state.size,
    puzzle: cloneGrid(state.puzzle),
    solution: cloneGrid(state.solution),
    grid: cloneGrid(state.puzzle),
    notes: emptyNotes(state.size),
    difficulty: state.difficulty,
    elapsed: 0,
    solved: false,
  );
}

// ==================== 时间格式化 ====================

String _pad2(int n) => n.toString().padLeft(2, '0');

/// 秒数格式化：mm:ss（超过 1 小时显示 h:mm:ss）。
String formatTime(int seconds) {
  final int s = math.max(0, seconds);
  final int h = s ~/ 3600;
  final int m = (s % 3600) ~/ 60;
  final int r = s % 60;
  return h > 0 ? '$h:${_pad2(m)}:${_pad2(r)}' : '${_pad2(m)}:${_pad2(r)}';
}

/// 最佳用时显示：无记录显示 --:--。
String formatBest(int? seconds) =>
    seconds == null ? '--:--' : formatTime(seconds);
