/// 高阶变体数独逻辑：约束校验器、唯一解求解器与十四种变体的题目生成。
///
/// 纯 Dart 实现（不依赖 Flutter），便于单元测试与复用。
library;

import 'dart:math' as math;

import 'sudoku_data.dart';
import 'sudoku_logic.dart';
import 'variant_data.dart';

/// 各变体各难度的目标提示数（实际提示数可能因唯一解限制略多）。
const Map<SudokuVariant, Map<Difficulty, int>> kVariantTargetGivens =
    <SudokuVariant, Map<Difficulty, int>>{
      SudokuVariant.killer: <Difficulty, int>{
        Difficulty.easy: 24,
        Difficulty.medium: 16,
        Difficulty.hard: 8,
        Difficulty.expert: 0,
      },
      SudokuVariant.product: <Difficulty, int>{
        Difficulty.easy: 30,
        Difficulty.medium: 22,
        Difficulty.hard: 14,
        Difficulty.expert: 6,
      },
      SudokuVariant.sandwich: <Difficulty, int>{
        Difficulty.easy: 24,
        Difficulty.medium: 16,
        Difficulty.hard: 8,
        Difficulty.expert: 0,
      },
      SudokuVariant.arrow: <Difficulty, int>{
        Difficulty.easy: 26,
        Difficulty.medium: 18,
        Difficulty.hard: 10,
        Difficulty.expert: 2,
      },
      SudokuVariant.diagonal: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.jigsaw: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.thermo: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.antiKnight: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.antiKing: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.nonConsecutive: <Difficulty, int>{
        Difficulty.easy: 26,
        Difficulty.medium: 18,
        Difficulty.hard: 10,
        Difficulty.expert: 2,
      },
      SudokuVariant.kropki: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.vx: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.germanWhisper: <Difficulty, int>{
        Difficulty.easy: 28,
        Difficulty.medium: 20,
        Difficulty.hard: 12,
        Difficulty.expert: 4,
      },
      SudokuVariant.mixed: <Difficulty, int>{
        Difficulty.easy: 18,
        Difficulty.medium: 10,
        Difficulty.hard: 5,
        Difficulty.expert: 0,
      },
    };

/// 一道高阶变体数独题。
class VariantPuzzle {
  const VariantPuzzle({
    required this.difficulty,
    required this.puzzle,
    required this.solution,
    required this.clues,
    required this.seed,
    required this.spec,
  });

  final Difficulty difficulty;

  /// 初始题面（0 = 玩家可填格）。
  final Grid puzzle;

  /// 完整解。
  final Grid solution;

  /// 题面提示数。
  final int clues;

  final int seed;

  /// 变体附加规则信息。
  final VariantSpec spec;

  GridSize get size => kVariantSize;

  SudokuVariant get variant => spec.variant;
}

/// 由变体题目生成初始对局状态。
GameState createVariantState(VariantPuzzle puzzle) {
  return GameState(
    size: kVariantSize,
    puzzle: cloneGrid(puzzle.puzzle),
    solution: cloneGrid(puzzle.solution),
    grid: cloneGrid(puzzle.puzzle),
    notes: emptyNotes(kVariantSize),
    difficulty: puzzle.difficulty,
    elapsed: 0,
    solved: false,
    variant: puzzle.variant,
    spec: puzzle.spec,
  );
}

// ==================== 约束校验器 ====================

/// 变体约束增量校验器：在回溯求解中判断某格能否填入指定数字。
class VariantValidator {
  VariantValidator(this.spec)
    : _regions = variantRegions(spec),
      _regionOf = List<int>.filled(kVariantCellCount, 0) {
    for (int i = 0; i < _regions.length; i++) {
      for (final int idx in _regions[i]) {
        if (idx >= 0 && idx < kVariantCellCount) _regionOf[idx] = i;
      }
    }
    for (int i = 0; i < spec.cages.length; i++) {
      for (final int idx in spec.cages[i].cells) {
        (_cellCages[idx] ??= <int>[]).add(i);
      }
    }
    for (int i = 0; i < spec.arrows.length; i++) {
      final Arrow arrow = spec.arrows[i];
      (_circleArrows[arrow.circle] ??= <int>[]).add(i);
      for (final int idx in arrow.arm) {
        (_armArrows[idx] ??= <int>[]).add(i);
      }
    }
    for (int i = 0; i < spec.thermos.length; i++) {
      for (final int idx in spec.thermos[i].cells) {
        (_cellThermos[idx] ??= <int>[]).add(i);
      }
    }
    for (int i = 0; i < spec.kropkiDots.length; i++) {
      final KropkiDot dot = spec.kropkiDots[i];
      (_cellDots[dot.a] ??= <int>[]).add(i);
      (_cellDots[dot.b] ??= <int>[]).add(i);
    }
    for (int i = 0; i < spec.vxClues.length; i++) {
      final VxClue clue = spec.vxClues[i];
      (_cellVx[clue.a] ??= <int>[]).add(i);
      (_cellVx[clue.b] ??= <int>[]).add(i);
    }
    for (int i = 0; i < spec.whispers.length; i++) {
      for (final int idx in spec.whispers[i].cells) {
        (_cellWhispers[idx] ??= <int>[]).add(i);
      }
    }
  }

  final VariantSpec spec;
  final List<List<int>> _regions;
  final List<int> _regionOf;
  final Map<int, List<int>> _cellCages = <int, List<int>>{};
  final Map<int, List<int>> _circleArrows = <int, List<int>>{};
  final Map<int, List<int>> _armArrows = <int, List<int>>{};
  final Map<int, List<int>> _cellThermos = <int, List<int>>{};
  final Map<int, List<int>> _cellDots = <int, List<int>>{};
  final Map<int, List<int>> _cellVx = <int, List<int>>{};
  final Map<int, List<int>> _cellWhispers = <int, List<int>>{};

  /// 在 [grid] 的空格 (r, c) 放 v 是否满足基础规则与变体约束。
  ///
  /// 要求 `grid[r][c] == 0`；检查期间会临时写入 v 并在返回前恢复为 0。
  bool allows(Grid grid, int r, int c, int v) {
    const int n = kVariantN;
    if (r < 0 || r >= n || c < 0 || c >= n) return false;
    if (v < 1 || v > n) return false;
    if (grid[r][c] != 0) return false;
    for (int i = 0; i < n; i++) {
      if (grid[r][i] == v || grid[i][c] == v) return false;
    }
    final int idx = r * n + c;
    final int regionIndex = _regionOf[idx];
    if (regionIndex >= 0 && regionIndex < _regions.length) {
      for (final int cell in _regions[regionIndex]) {
        if (cell != idx && grid[cell ~/ n][cell % n] == v) return false;
      }
    }
    if (spec.hasDiagonal) {
      if (r == c) {
        for (final int cell in kMainDiagonalCells) {
          if (cell != idx && grid[cell ~/ n][cell % n] == v) return false;
        }
      }
      if (r + c == n - 1) {
        for (final int cell in kAntiDiagonalCells) {
          if (cell != idx && grid[cell ~/ n][cell % n] == v) return false;
        }
      }
    }
    return allowsVariant(grid, r, c, v);
  }

  /// 仅校验变体约束（调用方已保证同行 / 同列 / 同宫不重复）。
  bool allowsVariant(Grid grid, int r, int c, int v) {
    if (grid[r][c] != 0) return false;
    final int idx = r * kVariantN + c;
    grid[r][c] = v;
    try {
      if (spec.isAntiKnight) {
        for (final (int dr, int dc) in kKnightOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= kVariantN || nc < 0 || nc >= kVariantN) {
            continue;
          }
          if (grid[nr][nc] == v) return false;
        }
      }
      if (spec.isAntiKing) {
        for (final (int dr, int dc) in kKingOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= kVariantN || nc < 0 || nc >= kVariantN) {
            continue;
          }
          if (grid[nr][nc] == v) return false;
        }
      }
      if (spec.isNonConsecutive) {
        for (final (int dr, int dc) in kOrthogonalOffsets) {
          final int nr = r + dr;
          final int nc = c + dc;
          if (nr < 0 || nr >= kVariantN || nc < 0 || nc >= kVariantN) {
            continue;
          }
          final int other = grid[nr][nc];
          if (other != 0 && (other - v).abs() == 1) return false;
        }
      }
      final List<int>? cages = _cellCages[idx];
      if (cages != null) {
        for (final int cageIndex in cages) {
          if (!_cageFeasible(grid, spec.cages[cageIndex])) return false;
        }
      }
      final Set<int> checked = <int>{};
      final List<int>? circles = _circleArrows[idx];
      if (circles != null) checked.addAll(circles);
      final List<int>? arms = _armArrows[idx];
      if (arms != null) checked.addAll(arms);
      for (final int arrowIndex in checked) {
        if (!_arrowFeasible(grid, spec.arrows[arrowIndex])) return false;
      }
      if (spec.hasSandwich) {
        final int? rowClue = spec.rowClue(r);
        if (rowClue != null && !_rowFeasible(grid, r, rowClue)) return false;
        final int? colClue = spec.colClue(c);
        if (colClue != null && !_colFeasible(grid, c, colClue)) return false;
      }
      final List<int>? thermos = _cellThermos[idx];
      if (thermos != null) {
        for (final int i in thermos) {
          if (!_thermoFeasible(grid, spec.thermos[i])) return false;
        }
      }
      final List<int>? dots = _cellDots[idx];
      if (dots != null) {
        for (final int i in dots) {
          if (!_kropkiFeasible(grid, spec.kropkiDots[i])) return false;
        }
      }
      final List<int>? vx = _cellVx[idx];
      if (vx != null) {
        for (final int i in vx) {
          if (!_vxFeasible(grid, spec.vxClues[i])) return false;
        }
      }
      final List<int>? whispers = _cellWhispers[idx];
      if (whispers != null) {
        for (final int i in whispers) {
          if (!_whisperFeasible(grid, spec.whispers[i])) return false;
        }
      }
      return true;
    } finally {
      grid[r][c] = 0;
    }
  }

  bool _thermoFeasible(Grid grid, Thermo thermo) {
    final List<int> cells = thermo.cells;
    final int len = cells.length;
    if (len > kVariantN) return false;
    int lastPos = -1;
    int lastVal = 0;
    for (int i = 0; i < len; i++) {
      final int idx = cells[i];
      final int v = grid[idx ~/ kVariantN][idx % kVariantN];
      if (v == 0) continue;
      if (lastPos < 0) {
        if (v < i + 1) return false;
      } else if (v - lastVal < i - lastPos) {
        return false;
      }
      lastPos = i;
      lastVal = v;
    }
    if (lastPos >= 0 && lastVal > kVariantN - (len - 1 - lastPos)) {
      return false;
    }
    return true;
  }

  bool _kropkiFeasible(Grid grid, KropkiDot dot) {
    final int va = grid[dot.a ~/ kVariantN][dot.a % kVariantN];
    final int vb = grid[dot.b ~/ kVariantN][dot.b % kVariantN];
    if (va == 0 && vb == 0) return true;
    if (va != 0 && vb != 0) {
      return dot.kind == KropkiKind.white
          ? (va - vb).abs() == 1
          : va == 2 * vb || vb == 2 * va;
    }
    if (dot.kind == KropkiKind.white) return true;
    final int known = va == 0 ? vb : va;
    return known <= 4 || known.isEven;
  }

  bool _vxFeasible(Grid grid, VxClue clue) {
    final int va = grid[clue.a ~/ kVariantN][clue.a % kVariantN];
    final int vb = grid[clue.b ~/ kVariantN][clue.b % kVariantN];
    if (va != 0 && vb != 0) return va + vb == clue.target;
    if (va == 0 && vb == 0) return true;
    final int known = va == 0 ? vb : va;
    final int remain = clue.target - known;
    return remain >= 1 && remain <= kVariantN && remain != known;
  }

  bool _whisperFeasible(Grid grid, WhisperLine line) {
    bool hasPartner(int v) => v <= 4 || v >= 6;
    final List<int> cells = line.cells;
    for (int i = 1; i < cells.length; i++) {
      final int a = cells[i - 1];
      final int b = cells[i];
      final int va = grid[a ~/ kVariantN][a % kVariantN];
      final int vb = grid[b ~/ kVariantN][b % kVariantN];
      if (va != 0 && vb != 0) {
        if ((va - vb).abs() < 5) return false;
      } else if (va != 0) {
        if (!hasPartner(va)) return false;
      } else if (vb != 0) {
        if (!hasPartner(vb)) return false;
      }
    }
    return true;
  }

  bool _cageFeasible(Grid grid, Cage cage) {
    final bool product = spec.isProduct;
    int usedMask = 0;
    int sum = 0;
    int prod = 1;
    int empty = 0;
    for (final int idx in cage.cells) {
      final int v = grid[idx ~/ kVariantN][idx % kVariantN];
      if (v == 0) {
        empty++;
        continue;
      }
      final int bit = 1 << (v - 1);
      if ((usedMask & bit) != 0) return false; // 笼内数字不重复
      usedMask |= bit;
      sum += v;
      prod *= v;
    }
    if (empty == 0) {
      return product ? prod == cage.target : sum == cage.target;
    }
    if (product) {
      if (prod > cage.target || cage.target % prod != 0) return false;
      final int quotient = cage.target ~/ prod;
      int minProd = 1;
      int maxProd = 1;
      int filled = 0;
      for (int d = 1; d <= kVariantN && filled < empty; d++) {
        if ((usedMask & (1 << (d - 1))) != 0) continue;
        minProd *= d;
        filled++;
      }
      if (filled < empty) return false;
      filled = 0;
      for (int d = kVariantN; d >= 1 && filled < empty; d--) {
        if ((usedMask & (1 << (d - 1))) != 0) continue;
        maxProd *= d;
        filled++;
      }
      return quotient >= minProd && quotient <= maxProd;
    }
    final int remaining = cage.target - sum;
    if (remaining <= 0) return false;
    int minSum = 0;
    int maxSum = 0;
    int filled = 0;
    for (int d = 1; d <= kVariantN && filled < empty; d++) {
      if ((usedMask & (1 << (d - 1))) != 0) continue;
      minSum += d;
      filled++;
    }
    if (filled < empty) return false;
    filled = 0;
    for (int d = kVariantN; d >= 1 && filled < empty; d--) {
      if ((usedMask & (1 << (d - 1))) != 0) continue;
      maxSum += d;
      filled++;
    }
    return remaining >= minSum && remaining <= maxSum;
  }

  bool _arrowFeasible(Grid grid, Arrow arrow) {
    final int circle =
        grid[arrow.circle ~/ kVariantN][arrow.circle % kVariantN];
    int sum = 0;
    int empty = 0;
    for (final int idx in arrow.arm) {
      final int v = grid[idx ~/ kVariantN][idx % kVariantN];
      if (v == 0) {
        empty++;
      } else {
        sum += v;
      }
    }
    if (empty == 0) {
      if (circle != 0) return circle == sum;
      return sum >= 1 && sum <= kVariantN;
    }
    if (circle != 0) {
      return sum + empty <= circle && circle <= sum + empty * kVariantN;
    }
    return sum + empty <= kVariantN;
  }

  bool _rowFeasible(Grid grid, int r, int clue) {
    final List<int> values = grid[r];
    final int pos1 = values.indexOf(1);
    final int pos9 = values.indexOf(9);
    if (pos1 < 0 || pos9 < 0) return true;
    final int lo = math.min(pos1, pos9) + 1;
    final int hi = math.max(pos1, pos9);
    int sum = 0;
    int empty = 0;
    for (int c = lo; c < hi; c++) {
      final int v = values[c];
      if (v == 0) {
        empty++;
      } else {
        sum += v;
      }
    }
    if (empty == 0) return sum == clue;
    return sum + empty <= clue && clue <= sum + empty * 9;
  }

  bool _colFeasible(Grid grid, int c, int clue) {
    final int pos1 = _findInCol(grid, c, 1);
    final int pos9 = _findInCol(grid, c, 9);
    if (pos1 < 0 || pos9 < 0) return true;
    final int lo = math.min(pos1, pos9) + 1;
    final int hi = math.max(pos1, pos9);
    int sum = 0;
    int empty = 0;
    for (int r = lo; r < hi; r++) {
      final int v = grid[r][c];
      if (v == 0) {
        empty++;
      } else {
        sum += v;
      }
    }
    if (empty == 0) return sum == clue;
    return sum + empty <= clue && clue <= sum + empty * 9;
  }

  int _findInCol(Grid grid, int c, int value) {
    for (int r = 0; r < kVariantN; r++) {
      if (grid[r][c] == value) return r;
    }
    return -1;
  }
}

// ==================== 唯一解求解器 ====================

/// 变体搜索的结果：解的个数（达到 limit 即停）与两解差异格。
class _VariantSearchResult {
  const _VariantSearchResult(
    this.count, {
    this.diffCell,
    this.aborted = false,
    this.solution,
  });

  final int count;

  /// 当 [findDiff] 为 true 且存在至少两个解时，首个解与次个解不同的一个空格下标。
  final int? diffCell;

  /// 是否因超出节点预算而提前中止（此时 [count] 不是精确解数）。
  final bool aborted;

  /// 搜索到的第一个完整解（找到解时有值）。
  final Grid? solution;
}

_VariantSearchResult _searchVariant(
  Grid grid,
  VariantSpec spec, {
  int limit = 2,
  bool findDiff = false,
  int? maxNodes,
  SudokuRng? rng,
}) {
  const int n = kVariantN;
  const int allMask = (1 << kVariantN) - 1;
  const _VariantSearchResult invalid = _VariantSearchResult(0);
  if (grid.length != n) return invalid;
  for (final List<int> row in grid) {
    if (row.length != n) return invalid;
  }
  final Grid g = cloneGrid(grid);
  for (final List<int> row in g) {
    for (final int v in row) {
      if (v < 0 || v > n) return invalid;
    }
  }
  final VariantValidator validator = VariantValidator(spec);
  final List<List<int>> regions = variantRegions(spec);
  final List<int> regionOf = List<int>.filled(kVariantCellCount, 0);
  for (int i = 0; i < regions.length; i++) {
    for (final int idx in regions[i]) {
      if (idx >= 0 && idx < kVariantCellCount) regionOf[idx] = i;
    }
  }
  final bool diagonal = spec.hasDiagonal;
  int regionIndex(int r, int c) => regionOf[r * n + c];
  bool onMain(int r, int c) => r == c;
  bool onAnti(int r, int c) => r + c == n - 1;

  final List<int> rowMask = List<int>.filled(n, 0);
  final List<int> colMask = List<int>.filled(n, 0);
  final List<int> regionMask = List<int>.filled(n, 0);
  int mainMask = 0;
  int antiMask = 0;

  // 先校验题面本身合法（基础冲突 + 对角线 / 不规则区域 + 附加规则），
  // 避免把错误题面当可解。
  for (int r = 0; r < n; r++) {
    for (int c = 0; c < n; c++) {
      final int v = g[r][c];
      if (v == 0) continue;
      final int bit = 1 << (v - 1);
      final int reg = regionIndex(r, c);
      final bool clash =
          (rowMask[r] & bit) != 0 ||
          (colMask[c] & bit) != 0 ||
          (reg >= 0 &&
              reg < regionMask.length &&
              (regionMask[reg] & bit) != 0) ||
          (diagonal && onMain(r, c) && (mainMask & bit) != 0) ||
          (diagonal && onAnti(r, c) && (antiMask & bit) != 0);
      if (clash) return invalid;
      g[r][c] = 0;
      final bool ok = validator.allows(g, r, c, v);
      g[r][c] = v;
      if (!ok) return invalid;
      rowMask[r] |= bit;
      colMask[c] |= bit;
      if (reg >= 0 && reg < regionMask.length) regionMask[reg] |= bit;
      if (diagonal) {
        if (onMain(r, c)) mainMask |= bit;
        if (onAnti(r, c)) antiMask |= bit;
      }
    }
  }

  int found = 0;
  int? diffCell;
  Grid? first;
  int nodes = 0;
  bool aborted = false;
  // 返回 true 表示已达 limit / 已找到差异格 / 超出节点预算，提前结束。
  bool search() {
    if (maxNodes != null && ++nodes > maxNodes) {
      aborted = true;
      return true;
    }
    int bestR = -1;
    int bestC = -1;
    int bestMask = 0;
    int bestCount = n + 1;
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (g[r][c] != 0) continue;
        final int reg = regionIndex(r, c);
        int mask =
            allMask &
            ~(rowMask[r] |
                colMask[c] |
                (reg >= 0 && reg < regionMask.length ? regionMask[reg] : 0));
        if (diagonal) {
          if (onMain(r, c)) mask &= ~mainMask;
          if (onAnti(r, c)) mask &= ~antiMask;
        }
        int validMask = 0;
        int count = 0;
        while (mask != 0) {
          final int bit = mask & -mask;
          mask ^= bit;
          final int v = bit.bitLength;
          if (validator.allowsVariant(g, r, c, v)) {
            validMask |= bit;
            count++;
            if (count >= bestCount) break; // 不可能更优，提前停止计数
          }
        }
        if (count == 0) return false;
        if (count < bestCount) {
          bestCount = count;
          bestR = r;
          bestC = c;
          bestMask = validMask;
          if (count == 1) break;
        }
      }
      if (bestCount == 1) break;
    }
    if (bestR < 0) {
      found++;
      if (first == null) {
        first = cloneGrid(g);
      } else if (findDiff) {
        final Grid other = first!;
        for (int r = 0; r < n; r++) {
          for (int c = 0; c < n; c++) {
            if (g[r][c] != other[r][c]) {
              diffCell = r * n + c;
              return true;
            }
          }
        }
      }
      return found >= limit;
    }
    final int reg = regionIndex(bestR, bestC);
    final bool main = onMain(bestR, bestC);
    final bool anti = onAnti(bestR, bestC);
    final List<int> candidates = <int>[];
    int remaining = bestMask;
    while (remaining != 0) {
      final int bit = remaining & -remaining;
      remaining ^= bit;
      candidates.add(bit.bitLength); // bit(1<<(v-1)) -> v
    }
    if (rng != null) _shuffle(candidates, rng);
    for (final int v in candidates) {
      final int bit = 1 << (v - 1);
      g[bestR][bestC] = v;
      rowMask[bestR] |= bit;
      colMask[bestC] |= bit;
      if (reg >= 0 && reg < regionMask.length) regionMask[reg] |= bit;
      if (diagonal) {
        if (main) mainMask |= bit;
        if (anti) antiMask |= bit;
      }
      final bool stop = search();
      g[bestR][bestC] = 0;
      rowMask[bestR] &= ~bit;
      colMask[bestC] &= ~bit;
      if (reg >= 0 && reg < regionMask.length) regionMask[reg] &= ~bit;
      if (diagonal) {
        if (main) mainMask &= ~bit;
        if (anti) antiMask &= ~bit;
      }
      if (stop) return true;
    }
    return false;
  }

  search();
  return _VariantSearchResult(
    found,
    diffCell: diffCell,
    aborted: aborted,
    solution: first,
  );
}

/// 变体题解的个数（最多数到 [limit] 个即返回，用于唯一解判定）。
///
/// [maxNodes] 为搜索节点上限；超出时返回已找到的解数（可能小于实际解数），
/// 用于生成时限制单次唯一解校验的耗时。
int countVariantSolutions(
  Grid grid,
  VariantSpec spec, {
  int limit = 2,
  int? maxNodes,
}) {
  return _searchVariant(grid, spec, limit: limit, maxNodes: maxNodes).count;
}

// ==================== 生成 ====================

void _shuffle<T>(List<T> list, SudokuRng rng) {
  for (int i = list.length - 1; i > 0; i--) {
    final int j = rng.nextInt(i + 1);
    final T tmp = list[i];
    list[i] = list[j];
    list[j] = tmp;
  }
}

List<int> _neighbors(int idx) {
  final int r = idx ~/ kVariantN;
  final int c = idx % kVariantN;
  return <int>[
    if (r > 0) idx - kVariantN,
    if (r < kVariantN - 1) idx + kVariantN,
    if (c > 0) idx - 1,
    if (c < kVariantN - 1) idx + 1,
  ];
}

List<int> _shuffledCells(SudokuRng rng) {
  final List<int> cells = List<int>.generate(kVariantCellCount, (int i) => i);
  _shuffle(cells, rng);
  return cells;
}

List<Cage> _generateCages(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty, {
  required bool product,
}) {
  final int maxSize = product
      ? switch (difficulty) {
          Difficulty.easy => 2,
          Difficulty.medium => 3,
          Difficulty.hard => 3,
          Difficulty.expert => 4,
        }
      : switch (difficulty) {
          Difficulty.easy => 3,
          Difficulty.medium => 4,
          Difficulty.hard => 5,
          Difficulty.expert => 5,
        };
  final double stopProbability = product
      ? (difficulty == Difficulty.easy ? 1.0 : 0.25)
      : (difficulty == Difficulty.easy ? 0.35 : 0.18);
  final List<bool> assigned = List<bool>.filled(kVariantCellCount, false);
  final List<List<int>> groups = <List<int>>[];
  for (final int start in _shuffledCells(rng)) {
    if (assigned[start]) continue;
    final List<int> cells = <int>[start];
    final Set<int> usedDigits = <int>{
      solution[start ~/ kVariantN][start % kVariantN],
    };
    assigned[start] = true;
    while (cells.length < maxSize) {
      if (cells.length >= 2 && rng.next() < stopProbability) break;
      final Set<int> candidates = <int>{};
      for (final int idx in cells) {
        for (final int nb in _neighbors(idx)) {
          if (assigned[nb]) continue;
          final int v = solution[nb ~/ kVariantN][nb % kVariantN];
          if (usedDigits.contains(v)) continue; // 笼内数字不能重复
          candidates.add(nb);
        }
      }
      if (candidates.isEmpty) break;
      final List<int> list = candidates.toList();
      _shuffle(list, rng);
      final int pick = list.first;
      cells.add(pick);
      usedDigits.add(solution[pick ~/ kVariantN][pick % kVariantN]);
      assigned[pick] = true;
    }
    cells.sort();
    groups.add(cells);
  }

  // 避免 1 格笼：将孤立格并入相邻笼，保持连通性。
  int i = 0;
  while (i < groups.length) {
    if (groups[i].length > 1) {
      i++;
      continue;
    }
    final int idx = groups[i].first;
    final int digit = solution[idx ~/ kVariantN][idx % kVariantN];
    int merged = -1;
    for (final int nb in _neighbors(idx)) {
      final int owner = groups.indexWhere(
        (List<int> g) =>
            g.contains(nb) && !_cellDigits(solution, g).contains(digit),
      );
      if (owner >= 0 && owner != i) {
        merged = owner;
        break;
      }
    }
    if (merged >= 0) {
      groups[merged].add(idx);
      groups[merged].sort();
      groups.removeAt(i);
    } else {
      // 无法合并且不重复数字时保留 1 格笼（等价于一个提示数）。
      i++;
    }
  }

  final List<Cage> cages = <Cage>[];
  for (final List<int> cells in groups) {
    int target = product ? 1 : 0;
    for (final int idx in cells) {
      final int v = solution[idx ~/ kVariantN][idx % kVariantN];
      if (product) {
        target *= v;
      } else {
        target += v;
      }
    }
    cages.add(Cage(cells: List<int>.unmodifiable(cells), target: target));
  }
  return List<Cage>.unmodifiable(cages);
}

VariantSpec _generateCageSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty, {
  required bool product,
}) {
  return VariantSpec(
    variant: product ? SudokuVariant.product : SudokuVariant.killer,
    cages: _generateCages(solution, rng, difficulty, product: product),
  );
}

VariantSpec _generateSandwichSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  final List<int?> rows = <int?>[
    for (int r = 0; r < kVariantN; r++) betweenSum(solution[r]),
  ];
  final List<int?> cols = <int?>[
    for (int c = 0; c < kVariantN; c++)
      betweenSum(<int>[for (int r = 0; r < kVariantN; r++) solution[r][c]]),
  ];
  final int hideTarget = switch (difficulty) {
    Difficulty.easy => 0,
    Difficulty.medium => 2,
    Difficulty.hard => 4,
    Difficulty.expert => 6,
  };
  // 先按难度随机隐藏部分行 / 列提示，随后挖空时再保证唯一解。
  final List<(bool, int)> clueSlots = <(bool, int)>[
    for (int r = 0; r < kVariantN; r++) (true, r),
    for (int c = 0; c < kVariantN; c++) (false, c),
  ];
  _shuffle(clueSlots, rng);
  for (int i = 0; i < hideTarget && i < clueSlots.length; i++) {
    final (bool isRow, int index) = clueSlots[i];
    if (isRow) {
      rows[index] = null;
    } else {
      cols[index] = null;
    }
  }
  return VariantSpec(
    variant: SudokuVariant.sandwich,
    rowClues: List<int?>.unmodifiable(rows),
    colClues: List<int?>.unmodifiable(cols),
  );
}

/// 只取指定格子集合在解中的数字，用于笼生成时避免重复数字。
Set<int> _cellDigits(Grid solution, List<int> cells) => <int>{
  for (final int idx in cells) solution[idx ~/ kVariantN][idx % kVariantN],
};

List<Arrow> _generateArrows(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty, {
  int? targetOverride,
}) {
  final int targetArrows =
      targetOverride ??
      switch (difficulty) {
        Difficulty.easy => 7,
        Difficulty.medium => 9,
        Difficulty.hard => 11,
        Difficulty.expert => 13,
      };
  final List<int> circles = <int>[
    for (int idx = 0; idx < kVariantCellCount; idx++)
      if (solution[idx ~/ kVariantN][idx % kVariantN] >= 3) idx,
  ];
  _shuffle(circles, rng);
  final List<bool> reserved = List<bool>.filled(kVariantCellCount, false);
  final List<Arrow> arrows = <Arrow>[];

  for (final int circle in circles) {
    if (arrows.length >= targetArrows) break;
    if (reserved[circle]) continue;
    final int target = solution[circle ~/ kVariantN][circle % kVariantN];
    final List<int> path = <int>[];
    final Set<int> inPath = <int>{circle};

    bool search(int current, int depth, int sum) {
      if (depth >= 2 && sum == target) return true;
      if (depth >= 4 || sum >= target) return false;
      final List<int> options = _neighbors(current);
      _shuffle(options, rng);
      for (final int nb in options) {
        if (reserved[nb] || inPath.contains(nb)) continue;
        final int v = solution[nb ~/ kVariantN][nb % kVariantN];
        if (sum + v > target) continue;
        path.add(nb);
        inPath.add(nb);
        if (search(nb, depth + 1, sum + v)) return true;
        path.removeLast();
        inPath.remove(nb);
      }
      return false;
    }

    if (search(circle, 0, 0)) {
      arrows.add(Arrow(circle: circle, arm: List<int>.unmodifiable(path)));
      reserved[circle] = true;
      for (final int idx in path) {
        reserved[idx] = true;
      }
    }
  }
  return List<Arrow>.unmodifiable(arrows);
}

VariantSpec _generateArrowSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  return VariantSpec(
    variant: SudokuVariant.arrow,
    arrows: _generateArrows(solution, rng, difficulty),
  );
}

/// 判断一组格子是否四邻域连通（用于生成合法的拼图数独区域）。
bool _cellsConnected(List<int> cells) {
  if (cells.isEmpty) return false;
  final Set<int> set = cells.toSet();
  final Set<int> seen = <int>{cells.first};
  final List<int> stack = <int>[cells.first];
  while (stack.isNotEmpty) {
    final int idx = stack.removeLast();
    for (final int nb in _neighbors(idx)) {
      if (set.contains(nb) && seen.add(nb)) stack.add(nb);
    }
  }
  return seen.length == cells.length;
}

/// 生成一组随机的、连通的 9 格不规则区域（共 9 个，恰好划分 81 格）。
///
/// 从标准 3×3 宫出发，反复尝试交换边界两侧的格子：
/// 只有双方区域交换后仍保持连通才接受。这样一定能得到合法划分，
/// 再要求足够多格子离开原始宫，保证外观确实是「奇形怪状」的拼图区域。
List<List<int>> _generateJigsawRegions(SudokuRng rng) {
  List<List<int>> best = <List<int>>[
    for (final List<int> region in kStandardBoxRegions) List<int>.of(region),
  ];
  int bestScore = -1;
  for (int attempt = 0; attempt < 80; attempt++) {
    final List<List<int>> groups = <List<int>>[
      for (final List<int> region in kStandardBoxRegions) List<int>.of(region),
    ];
    final List<int> owner = List<int>.filled(kVariantCellCount, 0);
    for (int i = 0; i < groups.length; i++) {
      for (final int idx in groups[i]) {
        owner[idx] = i;
      }
    }
    int swaps = 0;
    for (int tries = 0; tries < 1400 && swaps < 80; tries++) {
      final int a = rng.nextInt(kVariantCellCount);
      final List<int> neighbors = _neighbors(a);
      final int b = neighbors[rng.nextInt(neighbors.length)];
      final int ra = owner[a];
      final int rb = owner[b];
      if (ra == rb) continue;
      final List<int> newA = <int>[
        for (final int idx in groups[ra])
          if (idx != a) idx,
        b,
      ];
      final List<int> newB = <int>[
        for (final int idx in groups[rb])
          if (idx != b) idx,
        a,
      ];
      if (!_cellsConnected(newA) || !_cellsConnected(newB)) continue;
      newA.sort();
      newB.sort();
      groups[ra] = newA;
      groups[rb] = newB;
      owner[a] = rb;
      owner[b] = ra;
      swaps++;
    }
    int moved = 0;
    final Set<int> movedRegions = <int>{};
    for (int i = 0; i < groups.length; i++) {
      for (final int idx in groups[i]) {
        final int r = idx ~/ kVariantN;
        final int c = idx % kVariantN;
        final int standardBox = (r ~/ 3) * 3 + (c ~/ 3);
        if (standardBox != i) {
          moved++;
          movedRegions.add(i);
        }
      }
    }
    final int score = moved + (movedRegions.length == groups.length ? 100 : 0);
    if (score > bestScore) {
      bestScore = score;
      best = groups;
    }
    if (moved >= 18 && movedRegions.length == groups.length) {
      return <List<int>>[
        for (final List<int> region in groups) List<int>.unmodifiable(region),
      ];
    }
  }
  return <List<int>>[
    for (final List<int> region in best) List<int>.unmodifiable(region),
  ];
}

/// 生成拼图数独的合法区域，并找到一条满足这些区域的完整解。
///
/// 随机区域不一定有解；若搜索失败就重新生成区域。
({Grid solution, VariantSpec spec}) _generateJigsawSolvedSpec(SudokuRng rng) {
  for (int attempt = 0; attempt < 60; attempt++) {
    final List<List<int>> regions = _generateJigsawRegions(rng);
    final VariantSpec spec = VariantSpec(
      variant: SudokuVariant.jigsaw,
      regions: List<List<int>>.unmodifiable(regions),
    );
    final _VariantSearchResult result = _searchVariant(
      emptyGrid(GridSize.nine),
      spec,
      limit: 1,
      rng: rng,
      maxNodes: 200000,
    );
    if (result.solution != null) {
      return (solution: result.solution!, spec: spec);
    }
  }
  // 极端情况下的兜底：使用一定可解的标准宫区域（仍按拼图规则计算）。
  final VariantSpec fallback = VariantSpec(
    variant: SudokuVariant.jigsaw,
    regions: kStandardBoxRegions
        .map((List<int> region) => List<int>.unmodifiable(region))
        .toList(growable: false),
  );
  final _VariantSearchResult result = _searchVariant(
    emptyGrid(GridSize.nine),
    fallback,
    limit: 1,
    rng: rng,
    maxNodes: 500000,
  );
  final Grid? solution = result.solution;
  if (solution == null) {
    throw StateError('无法生成拼图数独完整解');
  }
  return (solution: solution, spec: fallback);
}

/// 单次唯一解校验的搜索节点预算：超出时保守地视为「不唯一」，保留该提示。
const int kVariantDigNodeBudget = 20000;

/// 从完整解逐格挖空：每次挖去一格后只有仍能证明唯一解才保留，
/// 提示数降到 [target] 即停止。
///
/// 单次校验受 [kVariantDigNodeBudget] 限制，因此极低提示数的难题
/// 可能提前停止（实际提示数略多于 target），但结果一定保证唯一解。
DigResult _buildVariantPuzzle(
  Grid solution,
  VariantSpec spec,
  int target,
  SudokuRng rng,
) {
  final Grid puzzle = cloneGrid(solution);
  int clues = kVariantCellCount;
  final int goal = math.max(0, target);
  for (final int idx in _shuffledCells(rng)) {
    if (clues <= goal) break;
    final int r = idx ~/ kVariantN;
    final int c = idx % kVariantN;
    if (puzzle[r][c] == 0) continue;
    final int backup = puzzle[r][c];
    puzzle[r][c] = 0;
    final _VariantSearchResult result = _searchVariant(
      puzzle,
      spec,
      limit: 2,
      maxNodes: kVariantDigNodeBudget,
    );
    if (!result.aborted && result.count == 1) {
      clues--;
    } else {
      puzzle[r][c] = backup; // 不唯一或无法在预算内证明 -> 回滚
    }
  }
  return DigResult(puzzle: puzzle, clues: clues);
}

/// 所有内部四邻域无向边（a < b），用于 Kropki / V/X 提示生成。
List<(int, int)> _allEdges() {
  final List<(int, int)> edges = <(int, int)>[];
  for (int r = 0; r < kVariantN; r++) {
    for (int c = 0; c < kVariantN; c++) {
      final int idx = r * kVariantN + c;
      if (c + 1 < kVariantN) edges.add((idx, idx + 1));
      if (r + 1 < kVariantN) edges.add((idx, idx + kVariantN));
    }
  }
  return edges;
}

int _solutionValue(Grid solution, int idx) =>
    solution[idx ~/ kVariantN][idx % kVariantN];

List<Thermo> _generateThermos(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty, {
  int? targetOverride,
}) {
  final int target =
      targetOverride ??
      switch (difficulty) {
        Difficulty.easy => 8,
        Difficulty.medium => 10,
        Difficulty.hard => 12,
        Difficulty.expert => 14,
      };
  const int maxLen = 5;
  final List<Thermo> thermos = <Thermo>[];
  final Set<String> seen = <String>{};
  final List<bool> used = List<bool>.filled(kVariantCellCount, false);

  for (int pass = 0; pass < 3 && thermos.length < target; pass++) {
    final List<int> starts = _shuffledCells(rng);
    for (final int start in starts) {
      if (thermos.length >= target) break;
      if (pass == 0 && used[start]) continue;
      List<int> best = <int>[];
      void dfs(int current, List<int> path) {
        if (path.length > best.length) best = List<int>.of(path);
        if (path.length >= maxLen) return;
        final List<int> options = _neighbors(current);
        _shuffle(options, rng);
        for (final int nb in options) {
          if (path.contains(nb)) continue;
          if (_solutionValue(solution, nb) <=
              _solutionValue(solution, current)) {
            continue;
          }
          if (pass == 0 && used[nb]) continue;
          path.add(nb);
          dfs(nb, path);
          path.removeLast();
          if (best.length >= maxLen) return;
        }
      }

      dfs(start, <int>[start]);
      if (best.length < 2) continue;
      final List<int> cells = List<int>.unmodifiable(best);
      if (!seen.add(cells.join(','))) continue;
      thermos.add(Thermo(cells: cells));
      for (final int idx in cells) {
        used[idx] = true;
      }
    }
  }
  return List<Thermo>.unmodifiable(thermos);
}

VariantSpec _generateThermoSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  return VariantSpec(
    variant: SudokuVariant.thermo,
    thermos: _generateThermos(solution, rng, difficulty),
  );
}

VariantSpec _generateKropkiSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  final int target = switch (difficulty) {
    Difficulty.easy => 8,
    Difficulty.medium => 10,
    Difficulty.hard => 12,
    Difficulty.expert => 14,
  };
  final List<KropkiDot> candidates = <KropkiDot>[];
  for (final (int a, int b) in _allEdges()) {
    final int va = _solutionValue(solution, a);
    final int vb = _solutionValue(solution, b);
    final KropkiKind? kind;
    if (va == 2 * vb || vb == 2 * va) {
      kind = KropkiKind.black;
    } else if ((va - vb).abs() == 1) {
      kind = KropkiKind.white;
    } else {
      kind = null;
    }
    if (kind != null) {
      candidates.add(KropkiDot(a: a, b: b, kind: kind));
    }
  }
  _shuffle(candidates, rng);
  final List<KropkiDot> dots = candidates.take(target).toList(growable: false);
  return VariantSpec(
    variant: SudokuVariant.kropki,
    kropkiDots: List<KropkiDot>.unmodifiable(dots),
  );
}

VariantSpec _generateVxSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  final int target = switch (difficulty) {
    Difficulty.easy => 8,
    Difficulty.medium => 10,
    Difficulty.hard => 12,
    Difficulty.expert => 14,
  };
  final List<VxClue> candidates = <VxClue>[];
  for (final (int a, int b) in _allEdges()) {
    final int sum = _solutionValue(solution, a) + _solutionValue(solution, b);
    if (sum == 5) {
      candidates.add(VxClue(a: a, b: b, kind: VxKind.v));
    } else if (sum == 10) {
      candidates.add(VxClue(a: a, b: b, kind: VxKind.x));
    }
  }
  _shuffle(candidates, rng);
  final List<VxClue> clues = candidates.take(target).toList(growable: false);
  return VariantSpec(
    variant: SudokuVariant.vx,
    vxClues: List<VxClue>.unmodifiable(clues),
  );
}

VariantSpec _generateWhisperSpec(
  Grid solution,
  SudokuRng rng,
  Difficulty difficulty,
) {
  final int target = switch (difficulty) {
    Difficulty.easy => 5,
    Difficulty.medium => 6,
    Difficulty.hard => 7,
    Difficulty.expert => 8,
  };
  const int maxLen = 6;
  final List<WhisperLine> lines = <WhisperLine>[];
  final Set<String> seen = <String>{};
  final List<bool> used = List<bool>.filled(kVariantCellCount, false);

  bool whispers(int a, int b) =>
      (_solutionValue(solution, a) - _solutionValue(solution, b)).abs() >= 5;

  for (int pass = 0; pass < 3 && lines.length < target; pass++) {
    final List<int> starts = _shuffledCells(rng);
    for (final int start in starts) {
      if (lines.length >= target) break;
      if (pass == 0 && used[start]) continue;
      List<int> best = <int>[];
      void dfs(int current, List<int> path) {
        if (path.length > best.length) best = List<int>.of(path);
        if (path.length >= maxLen) return;
        final List<int> options = _neighbors(current);
        _shuffle(options, rng);
        for (final int nb in options) {
          if (path.contains(nb)) continue;
          if (!whispers(current, nb)) continue;
          if (pass == 0 && used[nb]) continue;
          path.add(nb);
          dfs(nb, path);
          path.removeLast();
          if (best.length >= maxLen) return;
        }
      }

      dfs(start, <int>[start]);
      if (best.length < 2) continue;
      final List<int> cells = List<int>.unmodifiable(best);
      if (!seen.add(cells.join(','))) continue;
      lines.add(WhisperLine(cells: cells));
      for (final int idx in cells) {
        used[idx] = true;
      }
    }
  }
  return VariantSpec(
    variant: SudokuVariant.germanWhisper,
    whispers: List<WhisperLine>.unmodifiable(lines),
  );
}

Grid _generateConstraintSolution(
  VariantSpec spec,
  SudokuRng rng,
  String label,
) {
  Grid? solution;
  for (final int budget in <int>[200000, 1500000, 5000000]) {
    final _VariantSearchResult result = _searchVariant(
      emptyGrid(GridSize.nine),
      spec,
      limit: 1,
      rng: rng,
      maxNodes: budget,
    );
    if (result.solution != null) {
      solution = result.solution;
      break;
    }
  }
  if (solution == null) {
    throw StateError('无法生成$label完整解');
  }
  return solution;
}

/// 生成一道指定变体与难度的唯一解变体数独题。
VariantPuzzle generateVariantPuzzle(
  SudokuVariant variant,
  Difficulty difficulty, {
  int? seed,
}) {
  final int actualSeed = seed ?? randomSeed();
  final SudokuRng rng = SudokuRng(actualSeed);
  late Grid solution;
  late VariantSpec spec;
  switch (variant) {
    case SudokuVariant.diagonal:
      spec = const VariantSpec(variant: SudokuVariant.diagonal);
      _VariantSearchResult result = _searchVariant(
        emptyGrid(GridSize.nine),
        spec,
        limit: 1,
        rng: rng,
        maxNodes: 200000,
      );
      if (result.solution == null) {
        result = _searchVariant(
          emptyGrid(GridSize.nine),
          spec,
          limit: 1,
          rng: rng,
          maxNodes: 2000000,
        );
      }
      final Grid? diagonalSolution = result.solution;
      if (diagonalSolution == null) {
        throw StateError('无法生成对角线数独完整解');
      }
      solution = diagonalSolution;
    case SudokuVariant.jigsaw:
      final ({Grid solution, VariantSpec spec}) generated =
          _generateJigsawSolvedSpec(rng);
      solution = generated.solution;
      spec = generated.spec;
    case SudokuVariant.killer:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateCageSpec(solution, rng, difficulty, product: false);
    case SudokuVariant.product:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateCageSpec(solution, rng, difficulty, product: true);
    case SudokuVariant.sandwich:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateSandwichSpec(solution, rng, difficulty);
    case SudokuVariant.arrow:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateArrowSpec(solution, rng, difficulty);
    case SudokuVariant.thermo:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateThermoSpec(solution, rng, difficulty);
    case SudokuVariant.antiKnight:
      spec = const VariantSpec(variant: SudokuVariant.antiKnight);
      solution = _generateConstraintSolution(spec, rng, '反马数独');
    case SudokuVariant.antiKing:
      spec = const VariantSpec(variant: SudokuVariant.antiKing);
      solution = _generateConstraintSolution(spec, rng, '反王数独');
    case SudokuVariant.nonConsecutive:
      spec = const VariantSpec(variant: SudokuVariant.nonConsecutive);
      solution = _generateConstraintSolution(spec, rng, '连续数独');
    case SudokuVariant.kropki:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateKropkiSpec(solution, rng, difficulty);
    case SudokuVariant.vx:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateVxSpec(solution, rng, difficulty);
    case SudokuVariant.germanWhisper:
      solution = generateSolution(GridSize.nine, rng);
      spec = _generateWhisperSpec(solution, rng, difficulty);
    case SudokuVariant.mixed:
      // 先求满足无马约束的完整解，再在同一解上叠加杀手笼 / 温度计 / 箭头。
      solution = _generateConstraintSolution(
        const VariantSpec(variant: SudokuVariant.mixed),
        rng,
        '混合数独',
      );
      final int thermoCount = switch (difficulty) {
        Difficulty.easy => 5,
        Difficulty.medium => 6,
        Difficulty.hard => 7,
        Difficulty.expert => 8,
      };
      final int arrowCount = switch (difficulty) {
        Difficulty.easy => 4,
        Difficulty.medium => 5,
        Difficulty.hard => 6,
        Difficulty.expert => 7,
      };
      spec = VariantSpec(
        variant: SudokuVariant.mixed,
        cages: _generateCages(solution, rng, difficulty, product: false),
        thermos: _generateThermos(
          solution,
          rng,
          difficulty,
          targetOverride: thermoCount,
        ),
        arrows: _generateArrows(
          solution,
          rng,
          difficulty,
          targetOverride: arrowCount,
        ),
      );
  }
  final int target = kVariantTargetGivens[variant]![difficulty]!;
  final DigResult dug = _buildVariantPuzzle(solution, spec, target, rng);
  return VariantPuzzle(
    difficulty: difficulty,
    puzzle: dug.puzzle,
    solution: solution,
    clues: dug.clues,
    seed: actualSeed,
    spec: spec,
  );
}
