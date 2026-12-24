/// 数独基础常量：棋盘规格、宫形状、难度与目标提示数。
///
/// 逻辑与界面共用的枚举与数值集中在这里，规则计算全部放在
/// `sudoku_logic.dart`（纯函数，便于单元测试）。
library;

/// 棋盘规格：4×4 / 6×6 / 9×9。
///
/// 每种规格自带宫的形状：4×4 = 2×2 宫，6×6 = 2 行 3 列宫，9×9 = 3×3 宫。
enum GridSize {
  four(4, 2, 2),
  six(6, 2, 3),
  nine(9, 3, 3);

  const GridSize(this.size, this.boxRows, this.boxCols);

  /// 边长（每行 / 每列的格数），也是可填数字的上限。
  final int size;

  /// 每宫的行数。
  final int boxRows;

  /// 每宫的列数。
  final int boxCols;

  /// 规格显示名，如 `4×4`。
  String get label => '$size×$size';

  /// 下一档待解锁的规格：4×4 -> 6×6 -> 9×9，9×9 没有下一档。
  GridSize? get next => switch (this) {
    GridSize.four => GridSize.six,
    GridSize.six => GridSize.nine,
    GridSize.nine => null,
  };

  /// 解锁本规格所需的前置规格；4×4 无需前置。
  GridSize? get previous => switch (this) {
    GridSize.four => null,
    GridSize.six => GridSize.four,
    GridSize.nine => GridSize.six,
  };

  /// 按边长解析规格，非法值返回 null。
  static GridSize? fromSize(int? size) => switch (size) {
    4 => GridSize.four,
    6 => GridSize.six,
    9 => GridSize.nine,
    _ => null,
  };

  /// 按持久化标识（`4` / `6` / `9`）解析。
  static GridSize? fromCode(String? code) {
    final int? value = int.tryParse(code ?? '');
    return value == null ? null : fromSize(value);
  }

  /// 持久化标识。
  String get code => '$size';

  /// 全部规格（按解锁顺序）。
  static const List<GridSize> all = <GridSize>[
    GridSize.four,
    GridSize.six,
    GridSize.nine,
  ];
}

/// 难度四档：简单 / 中等 / 困难 / 专家。
enum Difficulty {
  easy('easy'),
  medium('medium'),
  hard('hard'),
  expert('expert');

  const Difficulty(this.code);

  /// 持久化标识。
  final String code;

  /// 按持久化标识解析，无法识别时返回 null。
  static Difficulty? fromCode(String? code) {
    if (code == null) return null;
    for (final difficulty in Difficulty.values) {
      if (difficulty.code == code) return difficulty;
    }
    return null;
  }

  /// 全部难度（从易到难）。
  static const List<Difficulty> all = Difficulty.values;
}

/// 完成当前宫格多少局后解锁下一档宫格。
const int kUnlockWins = 5;

/// 撤销历史上限（内存中保存，退出对局后清空）。
const int kUndoLimit = 200;

/// 最近通关记录最多保存多少条。
const int kMaxRecentRecords = 20;

/// 默认难度。
const Difficulty kDefaultDifficulty = Difficulty.easy;

/// 难度对应的目标提示数（题目里保留的已知数字个数），按棋盘规格分别设置。
///
/// 挖空到该数量即停；因需保证唯一解，实际提示数可能略多。
const Map<GridSize, Map<Difficulty, int>> kTargetClues =
    <GridSize, Map<Difficulty, int>>{
      GridSize.four: <Difficulty, int>{
        Difficulty.easy: 10,
        Difficulty.medium: 8,
        Difficulty.hard: 7,
        Difficulty.expert: 5,
      },
      GridSize.six: <Difficulty, int>{
        Difficulty.easy: 22,
        Difficulty.medium: 17,
        Difficulty.hard: 14,
        Difficulty.expert: 11,
      },
      GridSize.nine: <Difficulty, int>{
        Difficulty.easy: 42,
        Difficulty.medium: 36,
        Difficulty.hard: 30,
        Difficulty.expert: 25,
      },
    };

/// 指定规格与难度的目标提示数。
int targetClues(GridSize size, Difficulty difficulty) =>
    kTargetClues[size]![difficulty]!;
