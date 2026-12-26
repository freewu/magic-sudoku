/// 高阶变体数独的数据模型：变体类型、笼、箭头、提示、对角线与拼图区域。
///
/// 变体固定使用 9×9 棋盘（三明治数独依赖数字 1 与 9）。
/// 这里只放数据结构与序列化，求解 / 生成 / 校验逻辑在
/// `variant_logic.dart` 与 `sudoku_logic.dart` 中。
library;

import 'sudoku_data.dart';

/// 高阶变体玩法。
enum SudokuVariant {
  killer('killer'),
  product('product'),
  sandwich('sandwich'),
  arrow('arrow'),
  diagonal('diagonal'),
  jigsaw('jigsaw'),
  thermo('thermo'),
  antiKnight('anti_knight'),
  antiKing('anti_king'),
  nonConsecutive('non_consecutive'),
  kropki('kropki'),
  vx('vx'),
  germanWhisper('german_whisper'),
  mixed('mixed');

  const SudokuVariant(this.code);

  /// 持久化标识。
  final String code;

  /// 按持久化标识解析，无法识别时返回 null。
  static SudokuVariant? fromCode(String? code) {
    if (code == null) return null;
    for (final SudokuVariant variant in SudokuVariant.values) {
      if (variant.code == code) return variant;
    }
    return null;
  }

  /// 全部变体（按高阶页展示顺序）。
  static const List<SudokuVariant> all = SudokuVariant.values;
}

/// 变体棋盘固定规格：9×9。
const GridSize kVariantSize = GridSize.nine;

/// 变体棋盘边长。
const int kVariantN = 9;

/// 变体棋盘格子总数。
const int kVariantCellCount = kVariantN * kVariantN;

/// 标准 3×3 宫的格子下标（0..8 宫），供非拼图变体与求解器共用。
const List<List<int>> kStandardBoxRegions = <List<int>>[
  <int>[0, 1, 2, 9, 10, 11, 18, 19, 20],
  <int>[3, 4, 5, 12, 13, 14, 21, 22, 23],
  <int>[6, 7, 8, 15, 16, 17, 24, 25, 26],
  <int>[27, 28, 29, 36, 37, 38, 45, 46, 47],
  <int>[30, 31, 32, 39, 40, 41, 48, 49, 50],
  <int>[33, 34, 35, 42, 43, 44, 51, 52, 53],
  <int>[54, 55, 56, 63, 64, 65, 72, 73, 74],
  <int>[57, 58, 59, 66, 67, 68, 75, 76, 77],
  <int>[60, 61, 62, 69, 70, 71, 78, 79, 80],
];

/// 两条主对角线的格子下标。
const List<int> kMainDiagonalCells = <int>[0, 10, 20, 30, 40, 50, 60, 70, 80];
const List<int> kAntiDiagonalCells = <int>[8, 16, 24, 32, 40, 48, 56, 64, 72];

/// 四邻域方向（上下左右）。
const List<(int, int)> kOrthogonalOffsets = <(int, int)>[
  (-1, 0),
  (1, 0),
  (0, -1),
  (0, 1),
];

/// 八邻域方向（国王移动）。
const List<(int, int)> kKingOffsets = <(int, int)>[
  (-1, -1),
  (-1, 0),
  (-1, 1),
  (0, -1),
  (0, 1),
  (1, -1),
  (1, 0),
  (1, 1),
];

/// 骑士（马）步方向。
const List<(int, int)> kKnightOffsets = <(int, int)>[
  (-2, -1),
  (-2, 1),
  (-1, -2),
  (-1, 2),
  (1, -2),
  (1, 2),
  (2, -1),
  (2, 1),
];

/// 影响界面文案 / 图标配色的变体元信息由 UI 层根据 [SudokuVariant] 决定。

/// 虚线笼：一组格子与目标值（杀手为和，乘积为积）。
class Cage {
  const Cage({required this.cells, required this.target});

  /// 笼内格子下标（r * 9 + c，升序、无重复）。
  final List<int> cells;

  /// 目标值：杀手数独为数字之和，乘积数独为数字之积。
  final int target;

  Map<String, Object?> toJson() => <String, Object?>{
    'cells': cells,
    'target': target,
  };

  static Cage? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawCells = raw['cells'];
    final Object? rawTarget = raw['target'];
    if (rawCells is! List || rawCells.isEmpty || rawCells.length > 9) {
      return null;
    }
    if (rawTarget is! int || rawTarget < 1 || rawTarget > 362880) return null;
    final Set<int> seen = <int>{};
    final List<int> cells = <int>[];
    for (final Object? cell in rawCells) {
      if (cell is! int || cell < 0 || cell >= kVariantCellCount) return null;
      if (!seen.add(cell)) return null;
      cells.add(cell);
    }
    cells.sort();
    return Cage(cells: List<int>.unmodifiable(cells), target: rawTarget);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Cage || other.target != target) return false;
    if (other.cells.length != cells.length) return false;
    for (int i = 0; i < cells.length; i++) {
      if (other.cells[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(target, Object.hashAll(cells));
}

/// 箭头：圆圈格与其经过的格子串（不含圆圈）。
class Arrow {
  const Arrow({required this.circle, required this.arm});

  /// 圆圈格下标。
  final int circle;

  /// 箭头经过的格子下标（从圆圈向外排列，非空）。
  final List<int> arm;

  Map<String, Object?> toJson() => <String, Object?>{
    'circle': circle,
    'arm': arm,
  };

  static Arrow? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawCircle = raw['circle'];
    final Object? rawArm = raw['arm'];
    if (rawCircle is! int || rawCircle < 0 || rawCircle >= kVariantCellCount) {
      return null;
    }
    if (rawArm is! List || rawArm.isEmpty || rawArm.length > 8) return null;
    final Set<int> seen = <int>{rawCircle};
    final List<int> arm = <int>[];
    for (final Object? cell in rawArm) {
      if (cell is! int || cell < 0 || cell >= kVariantCellCount) return null;
      if (!seen.add(cell)) return null;
      arm.add(cell);
    }
    return Arrow(circle: rawCircle, arm: List<int>.unmodifiable(arm));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Arrow || other.circle != circle) return false;
    if (other.arm.length != arm.length) return false;
    for (int i = 0; i < arm.length; i++) {
      if (other.arm[i] != arm[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(circle, Object.hashAll(arm));
}

/// 温度计数独的一条温度计：从 [cells] 首格（球端）到末格数值严格递增。
class Thermo {
  const Thermo({required this.cells});

  /// 温度计经过的格子下标（从球端到尖端，至少 2 格）。
  final List<int> cells;

  Map<String, Object?> toJson() => <String, Object?>{'cells': cells};

  static Thermo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final List<int>? cells = _parsePath(raw['cells']);
    if (cells == null) return null;
    return Thermo(cells: List<int>.unmodifiable(cells));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! Thermo || other.cells.length != cells.length) return false;
    for (int i = 0; i < cells.length; i++) {
      if (other.cells[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cells);
}

/// 德国耳语数独的一条耳语线：相邻格子数字差至少为 5。
class WhisperLine {
  const WhisperLine({required this.cells});

  /// 耳语线经过的格子下标（相邻格四邻域相连，至少 2 格）。
  final List<int> cells;

  Map<String, Object?> toJson() => <String, Object?>{'cells': cells};

  static WhisperLine? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final List<int>? cells = _parsePath(raw['cells']);
    if (cells == null) return null;
    return WhisperLine(cells: List<int>.unmodifiable(cells));
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! WhisperLine || other.cells.length != cells.length) {
      return false;
    }
    for (int i = 0; i < cells.length; i++) {
      if (other.cells[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(cells);
}

/// Kropki 数独点的颜色。
enum KropkiKind {
  white('white'),
  black('black');

  const KropkiKind(this.code);

  final String code;

  static KropkiKind? fromCode(Object? raw) {
    if (raw is! String) return null;
    for (final KropkiKind kind in KropkiKind.values) {
      if (kind.code == raw) return kind;
    }
    return null;
  }
}

/// Kropki 数独的一条边提示：白点差 1，黑点两数成两倍关系。
class KropkiDot {
  const KropkiDot({required this.a, required this.b, required this.kind});

  final int a;
  final int b;
  final KropkiKind kind;

  Map<String, Object?> toJson() => <String, Object?>{
    'a': a,
    'b': b,
    'kind': kind.code,
  };

  static KropkiDot? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawA = raw['a'];
    final Object? rawB = raw['b'];
    final KropkiKind? kind = KropkiKind.fromCode(raw['kind']);
    if (rawA is! int || rawB is! int || kind == null) return null;
    if (!_isValidEdge(rawA, rawB)) return null;
    return KropkiDot(a: rawA, b: rawB, kind: kind);
  }

  @override
  bool operator ==(Object other) =>
      other is KropkiDot && other.a == a && other.b == b && other.kind == kind;

  @override
  int get hashCode => Object.hash(a, b, kind);
}

/// V/X 数独的提示类型：V 表示相邻两格和为 5，X 表示和为 10。
enum VxKind {
  v('v'),
  x('x');

  const VxKind(this.code);

  final String code;

  static VxKind? fromCode(Object? raw) {
    if (raw is! String) return null;
    for (final VxKind kind in VxKind.values) {
      if (kind.code == raw) return kind;
    }
    return null;
  }
}

/// V/X 数独的一条边提示。
class VxClue {
  const VxClue({required this.a, required this.b, required this.kind});

  final int a;
  final int b;
  final VxKind kind;

  int get target => kind == VxKind.v ? 5 : 10;

  Map<String, Object?> toJson() => <String, Object?>{
    'a': a,
    'b': b,
    'kind': kind.code,
  };

  static VxClue? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final Object? rawA = raw['a'];
    final Object? rawB = raw['b'];
    final VxKind? kind = VxKind.fromCode(raw['kind']);
    if (rawA is! int || rawB is! int || kind == null) return null;
    if (!_isValidEdge(rawA, rawB)) return null;
    return VxClue(a: rawA, b: rawB, kind: kind);
  }

  @override
  bool operator ==(Object other) =>
      other is VxClue && other.a == a && other.b == b && other.kind == kind;

  @override
  int get hashCode => Object.hash(a, b, kind);
}

bool _isOrthogonalNeighbor(int a, int b) {
  if (a < 0 || a >= kVariantCellCount || b < 0 || b >= kVariantCellCount) {
    return false;
  }
  final int ar = a ~/ kVariantN;
  final int ac = a % kVariantN;
  final int br = b ~/ kVariantN;
  final int bc = b % kVariantN;
  return (ar - br).abs() + (ac - bc).abs() == 1;
}

bool _isValidEdge(int a, int b) {
  if (a == b) return false;
  return _isOrthogonalNeighbor(a, b);
}

int _edgeKey(int a, int b) => a < b ? a * 100 + b : b * 100 + a;

List<int>? _parsePath(Object? raw) {
  if (raw is! List || raw.length < 2 || raw.length > kVariantN) return null;
  final Set<int> seen = <int>{};
  final List<int> cells = <int>[];
  for (final Object? item in raw) {
    if (item is! int || item < 0 || item >= kVariantCellCount) return null;
    if (!seen.add(item)) return null;
    if (cells.isNotEmpty && !_isOrthogonalNeighbor(cells.last, item)) {
      return null;
    }
    cells.add(item);
  }
  return cells;
}

List<T>? _parseLineList<T>(Object? raw, T? Function(Object?) parse) {
  if (raw is! List || raw.isEmpty) return null;
  final List<T> out = <T>[];
  for (final Object? item in raw) {
    final T? parsed = parse(item);
    if (parsed == null) return null;
    out.add(parsed);
  }
  return out;
}

/// 一道变体题目的附加规则信息。
class VariantSpec {
  const VariantSpec({
    required this.variant,
    this.cages = const <Cage>[],
    this.arrows = const <Arrow>[],
    this.rowClues = const <int?>[],
    this.colClues = const <int?>[],
    this.regions = const <List<int>>[],
    this.thermos = const <Thermo>[],
    this.kropkiDots = const <KropkiDot>[],
    this.vxClues = const <VxClue>[],
    this.whispers = const <WhisperLine>[],
  });

  final SudokuVariant variant;

  /// 杀手 / 乘积数独的笼。
  final List<Cage> cages;

  /// 箭头数独的箭头。
  final List<Arrow> arrows;

  /// 三明治数独行提示：长度 9，null 表示该行无提示。
  final List<int?> rowClues;

  /// 三明治数独列提示：长度 9，null 表示该列无提示。
  final List<int?> colClues;

  /// 不规则 / 拼图数独的 9 个 9 格连通区域（格子下标升序）。
  final List<List<int>> regions;

  /// 温度计数独的温度计线。
  final List<Thermo> thermos;

  /// Kropki 数独的边提示。
  final List<KropkiDot> kropkiDots;

  /// V/X 数独的边提示。
  final List<VxClue> vxClues;

  /// 德国耳语数独的耳语线。
  final List<WhisperLine> whispers;

  bool get _isMixed => variant == SudokuVariant.mixed;

  bool get hasCages =>
      variant == SudokuVariant.killer ||
      variant == SudokuVariant.product ||
      _isMixed;

  bool get isProduct => variant == SudokuVariant.product;

  bool get hasArrows =>
      variant == SudokuVariant.arrow || (_isMixed && arrows.isNotEmpty);

  bool get hasSandwich => variant == SudokuVariant.sandwich;

  bool get hasDiagonal => variant == SudokuVariant.diagonal;

  bool get isJigsaw => variant == SudokuVariant.jigsaw;

  bool get hasThermos =>
      (variant == SudokuVariant.thermo || _isMixed) && thermos.isNotEmpty;

  bool get isAntiKnight => variant == SudokuVariant.antiKnight || _isMixed;

  bool get isAntiKing => variant == SudokuVariant.antiKing;

  bool get isNonConsecutive => variant == SudokuVariant.nonConsecutive;

  bool get hasKropki =>
      variant == SudokuVariant.kropki && kropkiDots.isNotEmpty;

  bool get hasVx => variant == SudokuVariant.vx && vxClues.isNotEmpty;

  bool get hasWhispers =>
      variant == SudokuVariant.germanWhisper && whispers.isNotEmpty;

  /// 三明治指定行的提示（越界或无提示返回 null）。
  int? rowClue(int r) => r >= 0 && r < rowClues.length ? rowClues[r] : null;

  int? colClue(int c) => c >= 0 && c < colClues.length ? colClues[c] : null;

  Map<String, Object?> toJson() => <String, Object?>{
    'variant': variant.code,
    if (cages.isNotEmpty)
      'cages': cages.map((Cage cage) => cage.toJson()).toList(),
    if (arrows.isNotEmpty)
      'arrows': arrows.map((Arrow arrow) => arrow.toJson()).toList(),
    if (rowClues.isNotEmpty) 'rowClues': rowClues,
    if (colClues.isNotEmpty) 'colClues': colClues,
    if (regions.isNotEmpty)
      'regions': regions.map((List<int> region) => region).toList(),
    if (thermos.isNotEmpty)
      'thermos': thermos.map((Thermo thermo) => thermo.toJson()).toList(),
    if (kropkiDots.isNotEmpty)
      'kropkiDots': kropkiDots.map((KropkiDot dot) => dot.toJson()).toList(),
    if (vxClues.isNotEmpty)
      'vxClues': vxClues.map((VxClue clue) => clue.toJson()).toList(),
    if (whispers.isNotEmpty)
      'whispers': whispers
          .map((WhisperLine whisper) => whisper.toJson())
          .toList(),
  };

  /// 严格解析变体规则信息；缺失或非法返回 null。
  static VariantSpec? fromJson(Object? raw, SudokuVariant variant) {
    if (raw is! Map) return null;
    if (variant == SudokuVariant.killer || variant == SudokuVariant.product) {
      final List<Cage>? cages = _parseCageList(raw['cages']);
      if (cages == null) return null;
      return VariantSpec(
        variant: variant,
        cages: List<Cage>.unmodifiable(cages),
      );
    }
    if (variant == SudokuVariant.mixed) {
      // 混合数独：杀手笼 + 温度计 + 箭头 + 无马（由 variant 隐含）。
      final List<Cage>? cages = _parseCageList(raw['cages']);
      final List<Thermo>? thermos = _parseLineList<Thermo>(
        raw['thermos'],
        Thermo.fromJson,
      );
      final List<Arrow>? arrows = _parseLineList<Arrow>(
        raw['arrows'],
        Arrow.fromJson,
      );
      if (cages == null || thermos == null || arrows == null) return null;
      final Set<String> thermoSeen = <String>{};
      for (final Thermo thermo in thermos) {
        if (!thermoSeen.add(thermo.cells.join(','))) return null;
      }
      final Set<int> circles = <int>{};
      for (final Arrow arrow in arrows) {
        if (!circles.add(arrow.circle)) return null;
      }
      return VariantSpec(
        variant: variant,
        cages: List<Cage>.unmodifiable(cages),
        thermos: List<Thermo>.unmodifiable(thermos),
        arrows: List<Arrow>.unmodifiable(arrows),
      );
    }
    if (variant == SudokuVariant.arrow) {
      final Object? rawArrows = raw['arrows'];
      if (rawArrows is! List || rawArrows.isEmpty) return null;
      final List<Arrow> arrows = <Arrow>[];
      final Set<int> circles = <int>{};
      for (final Object? item in rawArrows) {
        final Arrow? arrow = Arrow.fromJson(item);
        if (arrow == null || !circles.add(arrow.circle)) return null;
        arrows.add(arrow);
      }
      return VariantSpec(
        variant: variant,
        arrows: List<Arrow>.unmodifiable(arrows),
      );
    }
    if (variant == SudokuVariant.diagonal) {
      return const VariantSpec(variant: SudokuVariant.diagonal);
    }
    if (variant == SudokuVariant.jigsaw) {
      final List<List<int>>? regions = _parseRegions(raw['regions']);
      if (regions == null) return null;
      return VariantSpec(
        variant: variant,
        regions: List<List<int>>.unmodifiable(regions),
      );
    }
    if (variant == SudokuVariant.thermo) {
      final List<Thermo>? thermos = _parseLineList<Thermo>(
        raw['thermos'],
        Thermo.fromJson,
      );
      if (thermos == null) return null;
      final Set<String> seen = <String>{};
      for (final Thermo thermo in thermos) {
        if (!seen.add(thermo.cells.join(','))) return null;
      }
      return VariantSpec(
        variant: variant,
        thermos: List<Thermo>.unmodifiable(thermos),
      );
    }
    if (variant == SudokuVariant.antiKnight ||
        variant == SudokuVariant.antiKing ||
        variant == SudokuVariant.nonConsecutive) {
      return VariantSpec(variant: variant);
    }
    if (variant == SudokuVariant.kropki) {
      final List<KropkiDot>? dots = _parseLineList<KropkiDot>(
        raw['kropkiDots'],
        KropkiDot.fromJson,
      );
      if (dots == null) return null;
      final Set<int> seen = <int>{};
      for (final KropkiDot dot in dots) {
        if (!seen.add(_edgeKey(dot.a, dot.b))) return null;
      }
      return VariantSpec(
        variant: variant,
        kropkiDots: List<KropkiDot>.unmodifiable(dots),
      );
    }
    if (variant == SudokuVariant.vx) {
      final List<VxClue>? clues = _parseLineList<VxClue>(
        raw['vxClues'],
        VxClue.fromJson,
      );
      if (clues == null) return null;
      final Set<int> seen = <int>{};
      for (final VxClue clue in clues) {
        if (!seen.add(_edgeKey(clue.a, clue.b))) return null;
      }
      return VariantSpec(
        variant: variant,
        vxClues: List<VxClue>.unmodifiable(clues),
      );
    }
    if (variant == SudokuVariant.germanWhisper) {
      final List<WhisperLine>? lines = _parseLineList<WhisperLine>(
        raw['whispers'],
        WhisperLine.fromJson,
      );
      if (lines == null) return null;
      final Set<String> seen = <String>{};
      for (final WhisperLine line in lines) {
        if (!seen.add(line.cells.join(','))) return null;
      }
      return VariantSpec(
        variant: variant,
        whispers: List<WhisperLine>.unmodifiable(lines),
      );
    }
    // 三明治：行 / 列提示至少有一侧存在。
    final List<int?> rows = _parseClues(raw['rowClues']);
    final List<int?> cols = _parseClues(raw['colClues']);
    bool validClue(int? value) =>
        value == null ||
        (value >= 0 && value <= 9 * 9); // 1 与 9 之间最多 7 个数字，理论上 ≤ 35
    if (!rows.every(validClue) || !cols.every(validClue)) return null;
    if (!rows.any((int? v) => v != null) && !cols.any((int? v) => v != null)) {
      return null;
    }
    return VariantSpec(
      variant: variant,
      rowClues: List<int?>.unmodifiable(rows),
      colClues: List<int?>.unmodifiable(cols),
    );
  }

  static List<Cage>? _parseCageList(Object? rawCages) {
    if (rawCages is! List || rawCages.isEmpty) return null;
    final List<Cage> cages = <Cage>[];
    final Set<int> seen = <int>{};
    for (final Object? item in rawCages) {
      final Cage? cage = Cage.fromJson(item);
      if (cage == null) return null;
      for (final int cell in cage.cells) {
        if (!seen.add(cell)) return null; // 笼之间不允许重叠
      }
      cages.add(cage);
    }
    if (seen.length != kVariantCellCount) return null;
    return cages;
  }

  static List<List<int>>? _parseRegions(Object? raw) {
    if (raw is! List || raw.length != 9) return null;
    final Set<int> seen = <int>{};
    final List<List<int>> regions = <List<int>>[];
    for (final Object? item in raw) {
      if (item is! List || item.length != kVariantN) return null;
      final List<int> cells = <int>[];
      for (final Object? cell in item) {
        if (cell is! int || cell < 0 || cell >= kVariantCellCount) return null;
        if (!seen.add(cell)) return null;
        cells.add(cell);
      }
      cells.sort();
      if (!_isConnectedRegion(cells)) return null;
      regions.add(List<int>.unmodifiable(cells));
    }
    if (seen.length != kVariantCellCount) return null;
    return List<List<int>>.unmodifiable(regions);
  }

  static bool _isConnectedRegion(List<int> cells) {
    final Set<int> set = cells.toSet();
    final Set<int> visited = <int>{cells.first};
    final List<int> stack = <int>[cells.first];
    while (stack.isNotEmpty) {
      final int idx = stack.removeLast();
      final int r = idx ~/ kVariantN;
      final int c = idx % kVariantN;
      final List<int> neighbors = <int>[
        if (r > 0) idx - kVariantN,
        if (r < kVariantN - 1) idx + kVariantN,
        if (c > 0) idx - 1,
        if (c < kVariantN - 1) idx + 1,
      ];
      for (final int nb in neighbors) {
        if (set.contains(nb) && visited.add(nb)) stack.add(nb);
      }
    }
    return visited.length == cells.length;
  }

  static List<int?> _parseClues(Object? raw) {
    final List<int?> out = List<int?>.filled(kVariantN, null);
    if (raw is! List) return out;
    for (int i = 0; i < kVariantN && i < raw.length; i++) {
      final Object? item = raw[i];
      if (item is int) out[i] = item;
    }
    return out;
  }
}
