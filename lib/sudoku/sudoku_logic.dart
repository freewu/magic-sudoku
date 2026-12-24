/// 数独核心逻辑：题目生成、规则校验、对局状态与序列化。
///
/// 全部为纯函数（除随机数与时间格式化外），不依赖 Flutter，便于单元测试。
/// 题目生成采用「随机回溯生成完整解 + 中心对称挖空 + 唯一解校验」，
/// 与 magic-tools 的数独实现保持一致，支持 4×4 / 6×6 / 9×9。
library;

import 'dart:math' as math;

import 'sudoku_data.dart';
import 'variant_data.dart';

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
    this.variant,
    this.spec,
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

  /// 高阶变体类型；null 表示经典数独。
  final SudokuVariant? variant;

  /// 高阶变体的附加规则信息；经典数独为 null。
  final VariantSpec? spec;

  bool get isVariant => variant != null;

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
      variant: variant,
      spec: spec,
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
    if (variant != null) 'variant': variant!.code,
    if (spec != null) 'spec': spec!.toJson(),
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

// ==================== 变体规则校验 ====================

/// 指定变体使用的区域划分：拼图数独使用自有区域，其余使用标准 3×3 宫。
List<List<int>> variantRegions(VariantSpec? spec) =>
    spec != null && spec.isJigsaw && spec.regions.isNotEmpty
    ? spec.regions
    : kStandardBoxRegions;

/// 格子所属区域下标（拼图数独返回其拼接区域，其余返回 3×3 宫序号）。
int variantRegionIndexOf(VariantSpec? spec, int cell) {
  if (spec != null && spec.isJigsaw && spec.regions.isNotEmpty) {
    for (int i = 0; i < spec.regions.length; i++) {
      if (spec.regions[i].contains(cell)) return i;
    }
  }
  final int r = cell ~/ kVariantN;
  final int c = cell % kVariantN;
  return (r ~/ 3) * 3 + (c ~/ 3);
}

bool _sameMainDiagonal(int r, int c) => r == c;

bool _sameAntiDiagonal(int r, int c) => r + c == kVariantN - 1;

/// 两格是否互为关联格：同行 / 同列 / 同区域，以及 X 数独的同对角线。
bool isPeerCell(
  int r1,
  int c1,
  int r2,
  int c2,
  GridSize size,
  VariantSpec? spec,
) {
  if (r1 == r2 && c1 == c2) return false;
  if (r1 == r2 || c1 == c2) return true;
  final int n = size.size;
  if (spec != null && spec.isJigsaw && spec.regions.isNotEmpty) {
    final int a = r1 * n + c1;
    final int b = r2 * n + c2;
    if (variantRegionIndexOf(spec, a) == variantRegionIndexOf(spec, b)) {
      return true;
    }
  } else if (r1 ~/ size.boxRows == r2 ~/ size.boxRows &&
      c1 ~/ size.boxCols == c2 ~/ size.boxCols) {
    return true;
  }
  if (spec != null && spec.hasDiagonal) {
    if (_sameMainDiagonal(r1, c1) && _sameMainDiagonal(r2, c2)) return true;
    if (_sameAntiDiagonal(r1, c1) && _sameAntiDiagonal(r2, c2)) return true;
  }
  if (spec != null) {
    final int dr = (r1 - r2).abs();
    final int dc = (c1 - c2).abs();
    if (spec.isAntiKnight && ((dr == 1 && dc == 2) || (dr == 2 && dc == 1))) {
      return true;
    }
    if (spec.isAntiKing && math.max(dr, dc) == 1) return true;
  }
  return false;
}

/// 变体关联格下标：同行 / 同列 / 同区域，X 数独额外包含两条对角线。
List<int> variantPeerIndices(int r, int c, GridSize size, VariantSpec? spec) {
  if (spec == null) return peerIndices(r, c, size);
  final Set<int> out = <int>{};
  final int n = size.size;
  for (int i = 0; i < n; i++) {
    if (i != c) out.add(r * n + i);
    if (i != r) out.add(i * n + c);
  }
  final int cell = r * n + c;
  final List<List<int>> regions = variantRegions(spec);
  final int regionIndex = variantRegionIndexOf(spec, cell);
  if (regionIndex >= 0 && regionIndex < regions.length) {
    for (final int idx in regions[regionIndex]) {
      if (idx != cell) out.add(idx);
    }
  }
  if (spec.hasDiagonal) {
    if (r == c) {
      for (int i = 0; i < n; i++) {
        if (i != r) out.add(i * n + i);
      }
    }
    if (r + c == n - 1) {
      for (int i = 0; i < n; i++) {
        if (i != r) out.add(i * n + (n - 1 - i));
      }
    }
  }
  void addOffsets(List<(int, int)> offsets) {
    for (final (int dr, int dc) in offsets) {
      final int nr = r + dr;
      final int nc = c + dc;
      if (nr < 0 || nr >= n || nc < 0 || nc >= n) continue;
      final int idx = nr * n + nc;
      if (idx != cell) out.add(idx);
    }
  }

  if (spec.isAntiKnight) addOffsets(kKnightOffsets);
  if (spec.isAntiKing) addOffsets(kKingOffsets);
  return out.toList();
}

bool _uniqueNineCells(Grid grid, List<int> cells) {
  if (cells.length != kVariantN) return false;
  int mask = 0;
  for (final int idx in cells) {
    final int v = grid[idx ~/ kVariantN][idx % kVariantN];
    if (v < 1 || v > kVariantN) return false;
    final int bit = 1 << (v - 1);
    if ((mask & bit) != 0) return false;
    mask |= bit;
  }
  return mask == (1 << kVariantN) - 1;
}

bool _isLatinSolved(Grid grid) {
  const int n = kVariantN;
  if (grid.length != n) return false;
  for (final List<int> row in grid) {
    if (row.length != n) return false;
  }
  List<int> indexLine(bool column, int index) => <int>[
    for (int i = 0; i < n; i++) column ? i * n + index : index * n + i,
  ];
  for (int r = 0; r < n; r++) {
    if (!_uniqueNineCells(grid, indexLine(false, r))) return false;
  }
  for (int c = 0; c < n; c++) {
    if (!_uniqueNineCells(grid, indexLine(true, c))) return false;
  }
  return true;
}

/// 一行 / 一列中数字 1 与 9 之间所有数字之和；缺少 1 或 9 时返回 null。
int? betweenSum(List<int> values) {
  final int pos1 = values.indexOf(1);
  final int pos9 = values.indexOf(9);
  if (pos1 < 0 || pos9 < 0) return null;
  final int lo = math.min(pos1, pos9) + 1;
  final int hi = math.max(pos1, pos9);
  int sum = 0;
  for (int i = lo; i < hi; i++) {
    sum += values[i];
  }
  return sum;
}

/// 变体附加约束是否全部满足（要求棋盘已填满）。
bool variantConstraintsSatisfied(Grid grid, VariantSpec spec) {
  const int n = kVariantN;
  if (grid.length != n) return false;
  for (final List<int> row in grid) {
    if (row.length != n) return false;
    for (final int v in row) {
      if (v < 1 || v > n) return false;
    }
  }
  if (spec.hasDiagonal) {
    if (!_uniqueNineCells(grid, kMainDiagonalCells) ||
        !_uniqueNineCells(grid, kAntiDiagonalCells)) {
      return false;
    }
  }
  if (spec.isJigsaw) {
    if (spec.regions.length != n) return false;
    for (final List<int> region in spec.regions) {
      if (!_uniqueNineCells(grid, region)) return false;
    }
  }
  for (final Cage cage in spec.cages) {
    int sum = 0;
    int product = 1;
    final Set<int> seen = <int>{};
    for (final int idx in cage.cells) {
      final int v = grid[idx ~/ n][idx % n];
      if (v == 0 || !seen.add(v)) return false;
      sum += v;
      product *= v;
    }
    if (spec.isProduct ? product != cage.target : sum != cage.target) {
      return false;
    }
  }
  for (final Arrow arrow in spec.arrows) {
    int sum = 0;
    for (final int idx in arrow.arm) {
      sum += grid[idx ~/ n][idx % n];
    }
    final int circle = grid[arrow.circle ~/ n][arrow.circle % n];
    if (circle == 0 || circle != sum) return false;
  }
  if (spec.hasSandwich) {
    for (int r = 0; r < n; r++) {
      final int? clue = spec.rowClue(r);
      if (clue == null) continue;
      if (betweenSum(grid[r]) != clue) return false;
    }
    for (int c = 0; c < n; c++) {
      final int? clue = spec.colClue(c);
      if (clue == null) continue;
      final List<int> values = <int>[for (int r = 0; r < n; r++) grid[r][c]];
      if (betweenSum(values) != clue) return false;
    }
  }
  if (spec.isAntiKnight) {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final int v = grid[r][c];
        for (final (int dr, int dc) in kKnightOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= n || nc < 0 || nc >= n) continue;
          if (grid[nr][nc] == v) return false;
        }
      }
    }
  }
  if (spec.isAntiKing) {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final int v = grid[r][c];
        for (final (int dr, int dc) in kKingOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= n || nc < 0 || nc >= n) continue;
          if (grid[nr][nc] == v) return false;
        }
      }
    }
  }
  if (spec.isNonConsecutive) {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final int v = grid[r][c];
        for (final (int dr, int dc) in kOrthogonalOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= n || nc < 0 || nc >= n) continue;
          final int other = grid[nr][nc];
          if (other != 0 && (other - v).abs() == 1) return false;
        }
      }
    }
  }
  for (final Thermo thermo in spec.thermos) {
    for (int i = 1; i < thermo.cells.length; i++) {
      final int prev = grid[thermo.cells[i - 1] ~/ n][thermo.cells[i - 1] % n];
      final int cur = grid[thermo.cells[i] ~/ n][thermo.cells[i] % n];
      if (prev == 0 || cur == 0 || prev >= cur) return false;
    }
  }
  for (final KropkiDot dot in spec.kropkiDots) {
    final int va = grid[dot.a ~/ n][dot.a % n];
    final int vb = grid[dot.b ~/ n][dot.b % n];
    if (va == 0 || vb == 0) return false;
    final bool ok = dot.kind == KropkiKind.white
        ? (va - vb).abs() == 1
        : va == 2 * vb || vb == 2 * va;
    if (!ok) return false;
  }
  for (final VxClue clue in spec.vxClues) {
    final int va = grid[clue.a ~/ n][clue.a % n];
    final int vb = grid[clue.b ~/ n][clue.b % n];
    if (va == 0 || vb == 0 || va + vb != clue.target) return false;
  }
  for (final WhisperLine line in spec.whispers) {
    for (int i = 1; i < line.cells.length; i++) {
      final int prev = grid[line.cells[i - 1] ~/ n][line.cells[i - 1] % n];
      final int cur = grid[line.cells[i] ~/ n][line.cells[i] % n];
      if (prev == 0 || cur == 0 || (prev - cur).abs() < 5) return false;
    }
  }
  return true;
}

/// 变体题是否完成：填满、基础数独合法且变体约束全部满足。
///
/// 拼图数独用不规则区域替代标准 3×3 宫，因此不检查标准宫。
bool isVariantSolved(Grid grid, VariantSpec spec) {
  if (spec.isJigsaw) {
    if (!_isLatinSolved(grid)) return false;
  } else if (!isSolvedGrid(grid)) {
    return false;
  }
  return variantConstraintsSatisfied(grid, spec);
}

/// 变体冲突格集合：基础冲突 + 笼 / 箭头 / 三明治违规格。
Set<int> variantConflictSet(Grid grid, VariantSpec spec) {
  const int n = kVariantN;
  final Set<int> out = <int>{};
  if (grid.length != n) return out;
  for (final List<int> row in grid) {
    if (row.length != n) return out;
  }

  void mark(List<int> cells) {
    final Map<int, List<int>> seen = <int, List<int>>{};
    for (final int idx in cells) {
      final int v = grid[idx ~/ n][idx % n];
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
  for (final List<int> region in variantRegions(spec)) {
    mark(region);
  }
  if (spec.hasDiagonal) {
    mark(kMainDiagonalCells);
    mark(kAntiDiagonalCells);
  }

  void markCell(int idx) {
    if (idx >= 0 && idx < n * n) out.add(idx);
  }

  int cellValue(int idx) => grid[idx ~/ n][idx % n];

  // 笼：笼内数字不可重复，且和 / 积必须可达目标。
  for (final Cage cage in spec.cages) {
    final Map<int, List<int>> seen = <int, List<int>>{};
    final List<int> filled = <int>[];
    int sum = 0;
    int product = 1;
    for (final int idx in cage.cells) {
      final int v = cellValue(idx);
      if (v == 0) continue;
      filled.add(idx);
      seen.putIfAbsent(v, () => <int>[]).add(idx);
      sum += v;
      product *= v;
    }
    for (final List<int> list in seen.values) {
      if (list.length > 1) out.addAll(list);
    }
    if (filled.isEmpty) continue;
    final bool complete = filled.length == cage.cells.length;
    if (spec.isProduct) {
      final bool impossible =
          product > cage.target ||
          cage.target % product != 0 ||
          (complete && product != cage.target);
      if (impossible) {
        out.addAll(complete ? cage.cells : filled);
      }
    } else {
      if (sum > cage.target || (complete && sum != cage.target)) {
        out.addAll(complete ? cage.cells : filled);
      }
    }
  }

  // 箭头：圆圈数字应等于箭头经过格子的和。
  for (final Arrow arrow in spec.arrows) {
    final int circle = cellValue(arrow.circle);
    int sum = 0;
    int empty = 0;
    for (final int idx in arrow.arm) {
      final int v = cellValue(idx);
      if (v == 0) {
        empty++;
      } else {
        sum += v;
      }
    }
    bool bad = false;
    if (empty == 0) {
      if (circle != 0 && circle != sum) bad = true;
      if (circle == 0 && (sum < 1 || sum > n)) bad = true;
    } else if (circle != 0) {
      if (sum >= circle || sum + empty > circle || sum + empty * n < circle) {
        bad = true;
      }
    } else if (sum + empty > n) {
      bad = true;
    }
    if (bad) {
      markCell(arrow.circle);
      for (final int idx in arrow.arm) {
        if (cellValue(idx) != 0) markCell(idx);
      }
    }
  }

  // 三明治：1 与 9 之间数字之和应等于提示。
  void checkLine(List<int> cells, int? clue) {
    if (clue == null) return;
    final List<int> values = <int>[for (final int idx in cells) cellValue(idx)];
    final int pos1 = values.indexOf(1);
    final int pos9 = values.indexOf(9);
    if (pos1 < 0 || pos9 < 0) return;
    final int lo = math.min(pos1, pos9) + 1;
    final int hi = math.max(pos1, pos9);
    int sum = 0;
    int empty = 0;
    for (int i = lo; i < hi; i++) {
      final int v = values[i];
      if (v == 0) {
        empty++;
      } else {
        sum += v;
      }
    }
    final bool bad = empty == 0
        ? sum != clue
        : sum + empty > clue || sum + empty * n < clue;
    if (!bad) return;
    markCell(cells[pos1]);
    markCell(cells[pos9]);
    for (int i = lo; i < hi; i++) {
      if (values[i] != 0) markCell(cells[i]);
    }
  }

  if (spec.hasSandwich) {
    for (int r = 0; r < n; r++) {
      checkLine(<int>[for (int c = 0; c < n; c++) r * n + c], spec.rowClue(r));
    }
    for (int c = 0; c < n; c++) {
      checkLine(<int>[for (int r = 0; r < n; r++) r * n + c], spec.colClue(c));
    }
  }

  void checkOffsets(
    List<(int, int)> offsets,
    bool Function(int v, int other) conflict,
  ) {
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        final int idx = r * n + c;
        final int v = cellValue(idx);
        if (v == 0) continue;
        for (final (int dr, int dc) in offsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= n || nc < 0 || nc >= n) continue;
          final int other = grid[nr][nc];
          if (other != 0 && conflict(v, other)) {
            markCell(idx);
            markCell(nr * n + nc);
          }
        }
      }
    }
  }

  if (spec.isAntiKnight) {
    checkOffsets(kKnightOffsets, (int v, int other) => v == other);
  }
  if (spec.isAntiKing) {
    checkOffsets(kKingOffsets, (int v, int other) => v == other);
  }
  if (spec.isNonConsecutive) {
    checkOffsets(
      kOrthogonalOffsets,
      (int v, int other) => (v - other).abs() == 1,
    );
  }

  // 温度计：相邻已填格须严格递增，且已知数字之间要留出足够递增空间。
  for (final Thermo thermo in spec.thermos) {
    final int len = thermo.cells.length;
    for (int i = 0; i < len; i++) {
      final int idx = thermo.cells[i];
      final int v = cellValue(idx);
      if (v == 0) continue;
      if (v < i + 1 || v > n - (len - 1 - i)) markCell(idx);
      for (int j = i + 1; j < len; j++) {
        final int other = cellValue(thermo.cells[j]);
        if (other == 0) continue;
        if (other - v < j - i) {
          markCell(idx);
          markCell(thermo.cells[j]);
        }
      }
    }
  }

  // Kropki 点：白点差 1，黑点两倍。
  for (final KropkiDot dot in spec.kropkiDots) {
    final int va = cellValue(dot.a);
    final int vb = cellValue(dot.b);
    if (va == 0 || vb == 0) continue;
    final bool ok = dot.kind == KropkiKind.white
        ? (va - vb).abs() == 1
        : va == 2 * vb || vb == 2 * va;
    if (!ok) {
      markCell(dot.a);
      markCell(dot.b);
    }
  }

  // V/X：V 和为 5，X 和为 10。
  for (final VxClue clue in spec.vxClues) {
    final int va = cellValue(clue.a);
    final int vb = cellValue(clue.b);
    if (va == 0 || vb == 0) continue;
    if (va + vb != clue.target) {
      markCell(clue.a);
      markCell(clue.b);
    }
  }

  // 德国耳语：相邻数字差至少 5。
  for (final WhisperLine line in spec.whispers) {
    for (int i = 1; i < line.cells.length; i++) {
      final int a = line.cells[i - 1];
      final int b = line.cells[i];
      final int va = cellValue(a);
      final int vb = cellValue(b);
      if (va == 0 && vb == 0) continue;
      if (va == 0 || vb == 0) {
        final int known = va == 0 ? vb : va;
        if (known == 5) markCell(va == 0 ? b : a);
        continue;
      }
      if ((va - vb).abs() < 5) {
        markCell(a);
        markCell(b);
      }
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
  final List<int> peers = state.spec == null
      ? peerIndices(r, c, state.size)
      : variantPeerIndices(r, c, state.size, state.spec);
  for (final int idx in peers) {
    final int pr = idx ~/ state.size.size;
    final int pc = idx % state.size.size;
    notes[pr][pc] &= ~bit;
  }
  if (state.spec != null && state.spec!.isNonConsecutive) {
    for (final (int dr, int dc) in kOrthogonalOffsets) {
      final int nr = r + dr;
      final int nc = c + dc;
      if (nr < 0 || nr >= state.size.size || nc < 0 || nc >= state.size.size) {
        continue;
      }
      if (v > 1) notes[nr][nc] &= ~(1 << (v - 2));
      if (v < state.size.size) notes[nr][nc] &= ~(1 << v);
    }
  }
  final bool solved = state.variant != null && state.spec != null
      ? isVariantSolved(grid, state.spec!)
      : isSolvedGrid(grid);
  return state.copyWith(grid: grid, notes: notes, solved: solved);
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
  SudokuVariant? variant;
  VariantSpec? spec;
  final Object? rawVariant = raw['variant'];
  if (rawVariant != null) {
    variant = SudokuVariant.fromCode(rawVariant.toString());
    if (variant == null || size != kVariantSize) return null;
    spec = VariantSpec.fromJson(raw['spec'], variant);
    if (spec == null) return null;
  }
  final bool solvedRaw = raw['solved'] == true;
  final bool solved = variant != null && spec != null
      ? solvedRaw && isVariantSolved(grid, spec)
      : solvedRaw;
  return GameState(
    size: size,
    puzzle: cloneGrid(puzzle),
    solution: cloneGrid(solution),
    grid: cloneGrid(grid),
    notes: cloneGrid(notes),
    difficulty: difficulty,
    elapsed: elapsed,
    solved: solved,
    variant: variant,
    spec: spec,
  );
}

/// 恢复对局时的初始状态（去掉玩家填写内容，保留题面 / 解 / 难度与变体规则）。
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
    variant: state.variant,
    spec: state.spec,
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
