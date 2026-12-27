import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../sudoku/sudoku_data.dart';
import '../../sudoku/sudoku_logic.dart';
import '../../sudoku/variant_data.dart';
import '../../theme/app_theme.dart';

/// 数独棋盘：负责渲染数字 / 候选数、选中格与高亮，不持有任何状态。
class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.state,
    required this.selected,
    required this.conflicts,
    required this.onTapCell,
    this.hintIndex,
    this.highlightSame = true,
    this.highlightPeers = true,
    this.accent,
    this.mirrorAxis,
  });

  final GameState state;
  final (int, int)? selected;

  /// 冲突格下标（r * size + c）。
  final Set<int> conflicts;
  final void Function(int r, int c) onTapCell;

  /// 最近一次提示填入的格子下标，短暂高亮。
  final int? hintIndex;
  final bool highlightSame;
  final bool highlightPeers;

  /// 可选的强调色（对战模式用于区分玩家）；默认使用主题主色。
  final Color? accent;

  /// 可选的镜像轴：[Axis.vertical] 为上下镜像（行逆序），
  /// [Axis.horizontal] 为左右镜像（列逆序）；文字保持正向可读。
  final Axis? mirrorAxis;

  @override
  Widget build(BuildContext context) {
    final GridSize size = state.size;
    final int n = size.size;
    final Color accentColor = accent ?? AppColors.primary;
    int logicalRow(int displayRow) =>
        mirrorAxis == Axis.vertical ? n - 1 - displayRow : displayRow;
    int logicalCol(int displayCol) =>
        mirrorAxis == Axis.horizontal ? n - 1 - displayCol : displayCol;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double boardSize = math.min(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          final double cellSize = boardSize / n;
          return Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outline, width: 2),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: <Widget>[
                Column(
                  children: <Widget>[
                    for (int displayRow = 0; displayRow < n; displayRow++)
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            for (
                              int displayCol = 0;
                              displayCol < n;
                              displayCol++
                            )
                              Expanded(
                                child: _BoardCell(
                                  state: state,
                                  r: logicalRow(displayRow),
                                  c: logicalCol(displayCol),
                                  cellSize: cellSize,
                                  isSelected:
                                      selected ==
                                      (
                                        logicalRow(displayRow),
                                        logicalCol(displayCol),
                                      ),
                                  isConflict: conflicts.contains(
                                    logicalRow(displayRow) * n +
                                        logicalCol(displayCol),
                                  ),
                                  isHint:
                                      hintIndex ==
                                      logicalRow(displayRow) * n +
                                          logicalCol(displayCol),
                                  highlight: _highlightFor(
                                    logicalRow(displayRow),
                                    logicalCol(displayCol),
                                  ),
                                  accent: accentColor,
                                  onTap: () => onTapCell(
                                    logicalRow(displayRow),
                                    logicalCol(displayCol),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: _GridLinesPainter(
                      size: size,
                      cellSize: cellSize,
                      lineColor: AppColors.outline.withValues(alpha: 0.55),
                      boxColor: AppColors.outline,
                      showBoxes: !(state.spec?.isJigsaw ?? false),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                if (state.spec != null)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _VariantOverlayPainter(
                        spec: state.spec!,
                        n: n,
                        cellSize: cellSize,
                        palette: AppColors.active,
                        mirrorAxis: mirrorAxis,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  _CellHighlight _highlightFor(int r, int c) {
    final (int, int)? sel = selected;
    if (sel == null || sel == (r, c)) return _CellHighlight.none;
    final GridSize size = state.size;
    if (highlightPeers) {
      final bool peer = isPeerCell(sel.$1, sel.$2, r, c, size, state.spec);
      if (peer) {
        // 同数字优先于关联格高亮，在 _BoardCell 中判定。
        final int selectedValue = state.grid[sel.$1][sel.$2];
        if (highlightSame &&
            selectedValue != 0 &&
            state.grid[r][c] == selectedValue) {
          return _CellHighlight.sameDigit;
        }
        return _CellHighlight.peer;
      }
    }
    if (highlightSame) {
      final int selectedValue = state.grid[sel.$1][sel.$2];
      if (selectedValue != 0 && state.grid[r][c] == selectedValue) {
        return _CellHighlight.sameDigit;
      }
    }
    return _CellHighlight.none;
  }
}

enum _CellHighlight { none, peer, sameDigit }

class _BoardCell extends StatelessWidget {
  const _BoardCell({
    required this.state,
    required this.r,
    required this.c,
    required this.cellSize,
    required this.isSelected,
    required this.isConflict,
    required this.isHint,
    required this.highlight,
    required this.accent,
    required this.onTap,
  });

  final GameState state;
  final int r;
  final int c;
  final double cellSize;
  final bool isSelected;
  final bool isConflict;
  final bool isHint;
  final _CellHighlight highlight;
  final Color accent;
  final VoidCallback onTap;

  bool get _isGiven => isGiven(state, r, c);

  Color _background(GridSize size) {
    if (isConflict) return AppColors.error.withValues(alpha: 0.18);
    if (isSelected) return accent.withValues(alpha: 0.22);
    if (isHint) return AppColors.tertiary.withValues(alpha: 0.22);
    if (highlight == _CellHighlight.sameDigit) {
      return AppColors.secondary.withValues(alpha: 0.16);
    }
    if (highlight == _CellHighlight.peer) {
      return accent.withValues(alpha: 0.07);
    }
    final bool alternate = state.spec?.isJigsaw ?? false
        ? variantRegionIndexOf(state.spec, r * size.size + c).isOdd
        : (r ~/ size.boxRows + c ~/ size.boxCols).isOdd;
    return alternate
        ? AppColors.surfaceHigh.withValues(alpha: 0.55)
        : Colors.transparent;
  }

  @override
  Widget build(BuildContext context) {
    final GridSize size = state.size;
    final int value = state.grid[r][c];
    final int noteMask = state.notes[r][c];

    Widget child;
    if (value != 0) {
      child = Center(
        child: Text(
          '$value',
          style: TextStyle(
            fontSize: cellSize * 0.52,
            fontWeight: _isGiven ? FontWeight.w700 : FontWeight.w600,
            color: isConflict
                ? AppColors.error
                : _isGiven
                ? AppColors.textPrimary
                : accent,
            height: 1,
          ),
        ),
      );
    } else if (noteMask != 0) {
      child = Padding(
        padding: EdgeInsets.all(cellSize * 0.10),
        child: _NotesGrid(
          mask: noteMask,
          size: size,
          fontSize: math.max(7.0, cellSize * 0.21),
        ),
      );
    } else {
      child = const SizedBox.expand();
    }

    return GestureDetector(
      key: Key('cell-$r-$c'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: _background(size),
          border: isSelected ? Border.all(color: accent, width: 2) : null,
        ),
        child: child,
      ),
    );
  }
}

class _NotesGrid extends StatelessWidget {
  const _NotesGrid({
    required this.mask,
    required this.size,
    required this.fontSize,
  });

  final int mask;
  final GridSize size;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final int rows = size.boxRows;
    final int cols = size.boxCols;
    final int digits = size.size;
    return Column(
      children: <Widget>[
        for (int row = 0; row < rows; row++)
          Expanded(
            child: Row(
              children: <Widget>[
                for (int col = 0; col < cols; col++)
                  Expanded(
                    child: Center(
                      child: (() {
                        final int digit = row * cols + col + 1;
                        if (digit > digits) return const SizedBox.shrink();
                        final bool on = (mask & (1 << (digit - 1))) != 0;
                        return Text(
                          on ? '$digit' : '',
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            height: 1,
                          ),
                        );
                      })(),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 在棋盘上绘制内部格线：宫边界加粗。
class _GridLinesPainter extends CustomPainter {
  const _GridLinesPainter({
    required this.size,
    required this.cellSize,
    required this.lineColor,
    required this.boxColor,
    this.showBoxes = true,
  });

  final GridSize size;
  final double cellSize;
  final Color lineColor;
  final Color boxColor;

  /// 拼图数独没有标准 3×3 宫，所有基础格线统一用细线。
  final bool showBoxes;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final int n = size.size;
    final double width = cellSize * n;
    final Paint thin = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    final Paint thick = Paint()
      ..color = boxColor
      ..strokeWidth = 2;

    for (int i = 1; i < n; i++) {
      final bool isBoxRow = showBoxes && i % size.boxRows == 0;
      final Paint paint = isBoxRow ? thick : thin;
      final double offset = i * cellSize;
      canvas.drawLine(Offset(0, offset), Offset(width, offset), paint);
      final bool isBoxCol = showBoxes && i % size.boxCols == 0;
      final Paint vPaint = isBoxCol ? thick : thin;
      canvas.drawLine(Offset(offset, 0), Offset(offset, width), vPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridLinesPainter oldDelegate) {
    return oldDelegate.size != size ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.boxColor != boxColor ||
        oldDelegate.showBoxes != showBoxes;
  }
}

/// 在棋盘上叠加高阶变体规则：虚线笼 / 目标值、箭头、三明治提示、对角线与拼图区域边界。
class _VariantOverlayPainter extends CustomPainter {
  const _VariantOverlayPainter({
    required this.spec,
    required this.n,
    required this.cellSize,
    required this.palette,
    this.mirrorAxis,
  });

  final VariantSpec spec;
  final int n;
  final double cellSize;
  final AppPalette palette;
  final Axis? mirrorAxis;

  int _displayRow(int r) => mirrorAxis == Axis.vertical ? n - 1 - r : r;
  int _displayCol(int c) => mirrorAxis == Axis.horizontal ? n - 1 - c : c;
  int _logicalRow(int dr) => mirrorAxis == Axis.vertical ? n - 1 - dr : dr;
  int _logicalCol(int dc) => mirrorAxis == Axis.horizontal ? n - 1 - dc : dc;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    if (spec.hasCages) _paintCages(canvas);
    if (spec.hasArrows) _paintArrows(canvas);
    if (spec.hasSandwich) _paintSandwich(canvas);
    if (spec.hasDiagonal) _paintDiagonal(canvas);
    if (spec.isJigsaw) _paintJigsaw(canvas);
    if (spec.hasThermos) _paintThermos(canvas);
    if (spec.hasWhispers) _paintWhispers(canvas);
    if (spec.hasKropki) _paintKropki(canvas);
    if (spec.hasVx) _paintVx(canvas);
  }

  void _paintThermos(Canvas canvas) {
    final Paint line = Paint()
      ..color = palette.orange.withValues(alpha: 0.30)
      ..strokeWidth = math.max(3.0, cellSize * 0.18)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint bulb = Paint()
      ..color = palette.orange.withValues(alpha: 0.38)
      ..style = PaintingStyle.fill;
    final Paint bulbRing = Paint()
      ..color = palette.orange.withValues(alpha: 0.72)
      ..strokeWidth = math.max(1.2, cellSize * 0.05)
      ..style = PaintingStyle.stroke;
    for (final Thermo thermo in spec.thermos) {
      if (thermo.cells.isEmpty) continue;
      final List<Offset> points = <Offset>[
        for (final int cell in thermo.cells) _cellCenter(cell),
      ];
      if (points.length >= 2) {
        final Path path = Path()..moveTo(points.first.dx, points.first.dy);
        for (int i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }
        canvas.drawPath(path, line);
      }
      final Offset start = points.first;
      canvas.drawCircle(start, cellSize * 0.20, bulb);
      canvas.drawCircle(start, cellSize * 0.20, bulbRing);
    }
  }

  void _paintWhispers(Canvas canvas) {
    final Paint halo = Paint()
      ..color = palette.tertiary.withValues(alpha: 0.16)
      ..strokeWidth = math.max(3.0, cellSize * 0.22)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint line = Paint()
      ..color = palette.tertiary.withValues(alpha: 0.55)
      ..strokeWidth = math.max(1.2, cellSize * 0.055)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final WhisperLine whisper in spec.whispers) {
      if (whisper.cells.length < 2) continue;
      final List<Offset> points = <Offset>[
        for (final int cell in whisper.cells) _cellCenter(cell),
      ];
      final Path path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, halo);
      canvas.drawPath(path, line);
    }
  }

  void _paintKropki(Canvas canvas) {
    for (final KropkiDot dot in spec.kropkiDots) {
      final Offset mid = (_cellCenter(dot.a) + _cellCenter(dot.b)) / 2;
      final double radius = math.max(2.4, cellSize * 0.105);
      if (dot.kind == KropkiKind.white) {
        canvas.drawCircle(mid, radius, Paint()..color = palette.kropkiWhite);
        canvas.drawCircle(
          mid,
          radius,
          Paint()
            ..color = palette.kropkiBlack
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, cellSize * 0.035),
        );
      } else {
        canvas.drawCircle(mid, radius, Paint()..color = palette.kropkiBlack);
        canvas.drawCircle(
          mid,
          radius,
          Paint()
            ..color = palette.kropkiWhite.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, cellSize * 0.035),
        );
      }
    }
  }

  void _paintVx(Canvas canvas) {
    final double radius = math.max(6.0, cellSize * 0.18);
    final Paint fill = Paint()..color = palette.surface.withValues(alpha: 0.94);
    final Paint stroke = Paint()
      ..color = palette.secondary.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, cellSize * 0.04);
    for (final VxClue clue in spec.vxClues) {
      final Offset mid = (_cellCenter(clue.a) + _cellCenter(clue.b)) / 2;
      canvas.drawCircle(mid, radius, fill);
      canvas.drawCircle(mid, radius, stroke);
      final String label = clue.kind == VxKind.v ? 'V' : 'X';
      final TextPainter painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: math.max(7.0, cellSize * 0.24),
            fontWeight: FontWeight.w800,
            color: palette.secondary,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      painter.paint(
        canvas,
        Offset(mid.dx - painter.width / 2, mid.dy - painter.height / 2),
      );
    }
  }

  void _paintDiagonal(Canvas canvas) {
    final double side = cellSize * n;
    final Paint paint = Paint()
      ..color = palette.primary.withValues(alpha: 0.20)
      ..strokeWidth = math.max(3.0, cellSize * 0.16)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, 0), Offset(side, side), paint);
    canvas.drawLine(Offset(side, 0), Offset(0, side), paint);
  }

  void _paintJigsaw(Canvas canvas) {
    final List<List<int>> regions = variantRegions(spec);
    if (regions.length != n) return;
    final List<int> regionOf = List<int>.filled(n * n, -1);
    for (int i = 0; i < regions.length; i++) {
      for (final int cell in regions[i]) {
        if (cell >= 0 && cell < n * n) regionOf[cell] = i;
      }
    }
    final Paint paint = Paint()
      ..color = palette.primary.withValues(alpha: 0.78)
      ..strokeWidth = math.max(2.2, cellSize * 0.075)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void drawEdge(Offset a, Offset b) => canvas.drawLine(a, b, paint);
    for (int dr = 0; dr < n; dr++) {
      for (int dc = 0; dc < n; dc++) {
        final int r = _logicalRow(dr);
        final int c = _logicalCol(dc);
        final int reg = regionOf[r * n + c];
        final double x = dc * cellSize;
        final double y = dr * cellSize;
        if (dr == 0 || regionOf[_logicalRow(dr - 1) * n + c] != reg) {
          drawEdge(Offset(x, y), Offset(x + cellSize, y));
        }
        if (dr == n - 1 || regionOf[_logicalRow(dr + 1) * n + c] != reg) {
          drawEdge(Offset(x, y + cellSize), Offset(x + cellSize, y + cellSize));
        }
        if (dc == 0 || regionOf[r * n + _logicalCol(dc - 1)] != reg) {
          drawEdge(Offset(x, y), Offset(x, y + cellSize));
        }
        if (dc == n - 1 || regionOf[r * n + _logicalCol(dc + 1)] != reg) {
          drawEdge(Offset(x + cellSize, y), Offset(x + cellSize, y + cellSize));
        }
      }
    }
  }

  void _paintCages(Canvas canvas) {
    final Map<int, int> cageOf = <int, int>{};
    for (int i = 0; i < spec.cages.length; i++) {
      for (final int cell in spec.cages[i].cells) {
        cageOf[cell] = i;
      }
    }
    final Paint stroke = Paint()
      ..color = palette.textSecondary.withValues(alpha: 0.85)
      ..strokeWidth = math.max(1.1, cellSize * 0.045)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final double dash = math.max(3.0, cellSize * 0.14);
    final double gap = math.max(2.0, cellSize * 0.09);
    for (int i = 0; i < spec.cages.length; i++) {
      final Set<int> cells = spec.cages[i].cells.toSet();
      for (int dr = 0; dr < n; dr++) {
        for (int dc = 0; dc < n; dc++) {
          final int r = _logicalRow(dr);
          final int c = _logicalCol(dc);
          final int cell = r * n + c;
          if (!cells.contains(cell)) continue;
          final double x = dc * cellSize;
          final double y = dr * cellSize;
          final bool openTop =
              dr == 0 || !cells.contains(_logicalRow(dr - 1) * n + c);
          final bool openBottom =
              dr == n - 1 || !cells.contains(_logicalRow(dr + 1) * n + c);
          final bool openLeft =
              dc == 0 || !cells.contains(r * n + _logicalCol(dc - 1));
          final bool openRight =
              dc == n - 1 || !cells.contains(r * n + _logicalCol(dc + 1));
          if (openTop) {
            _dashedLine(
              canvas,
              Offset(x, y),
              Offset(x + cellSize, y),
              stroke,
              dash,
              gap,
            );
          }
          if (openBottom) {
            _dashedLine(
              canvas,
              Offset(x, y + cellSize),
              Offset(x + cellSize, y + cellSize),
              stroke,
              dash,
              gap,
            );
          }
          if (openLeft) {
            _dashedLine(
              canvas,
              Offset(x, y),
              Offset(x, y + cellSize),
              stroke,
              dash,
              gap,
            );
          }
          if (openRight) {
            _dashedLine(
              canvas,
              Offset(x + cellSize, y),
              Offset(x + cellSize, y + cellSize),
              stroke,
              dash,
              gap,
            );
          }
        }
      }
      final int anchor = spec.cages[i].cells.reduce(math.min);
      final String label = '${spec.cages[i].target}';
      _paintCornerLabel(
        canvas,
        label,
        row: _displayRow(anchor ~/ n),
        col: _displayCol(anchor % n),
        alignRight: mirrorAxis == Axis.horizontal,
        alignBottom: mirrorAxis == Axis.vertical,
        color: palette.textSecondary,
        bold: true,
      );
    }
  }

  void _paintArrows(Canvas canvas) {
    final Color color = palette.primary.withValues(alpha: 0.62);
    final Paint line = Paint()
      ..color = color
      ..strokeWidth = math.max(1.2, cellSize * 0.05)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint ring = Paint()
      ..color = palette.primary.withValues(alpha: 0.8)
      ..strokeWidth = math.max(1.3, cellSize * 0.055)
      ..style = PaintingStyle.stroke;
    final Paint halo = Paint()
      ..color = palette.primary.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    for (final Arrow arrow in spec.arrows) {
      final Offset center = _cellCenter(arrow.circle);
      canvas.drawCircle(center, cellSize * 0.40, halo);
      canvas.drawCircle(center, cellSize * 0.40, ring);
      final List<Offset> points = <Offset>[
        center,
        for (final int cell in arrow.arm) _cellCenter(cell),
      ];
      if (points.length < 2) continue;
      final Path path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, line);
      final Offset tip = points.last;
      final Offset prev = points[points.length - 2];
      final Offset delta = tip - prev;
      final double length = delta.distance;
      if (length <= 0.01) continue;
      final Offset dir = delta / length;
      final Offset normal = Offset(-dir.dy, dir.dx);
      final double head = math.max(4.0, cellSize * 0.20);
      final Offset left = tip - dir * head + normal * (head * 0.55);
      final Offset right = tip - dir * head - normal * (head * 0.55);
      canvas.drawLine(tip, left, line);
      canvas.drawLine(tip, right, line);
    }
  }

  void _paintSandwich(Canvas canvas) {
    final bool mirrorH = mirrorAxis == Axis.horizontal;
    final bool mirrorV = mirrorAxis == Axis.vertical;
    for (int r = 0; r < n; r++) {
      final int? clue = spec.rowClue(r);
      if (clue == null) continue;
      _paintCornerLabel(
        canvas,
        '$clue',
        row: _displayRow(r),
        col: mirrorH ? n - 1 : 0,
        alignRight: mirrorH,
        alignBottom: mirrorV,
        color: palette.warning,
        bold: true,
        badge: true,
      );
    }
    for (int c = 0; c < n; c++) {
      final int? clue = spec.colClue(c);
      if (clue == null) continue;
      _paintCornerLabel(
        canvas,
        '$clue',
        row: mirrorV ? n - 1 : 0,
        col: _displayCol(c),
        alignRight: !mirrorH,
        alignBottom: mirrorV,
        color: palette.warning,
        bold: true,
        badge: true,
      );
    }
  }

  Offset _cellCenter(int cell) {
    final int r = _displayRow(cell ~/ n);
    final int c = _displayCol(cell % n);
    return Offset((c + 0.5) * cellSize, (r + 0.5) * cellSize);
  }

  void _paintCornerLabel(
    Canvas canvas,
    String text, {
    required int row,
    required int col,
    required bool alignRight,
    required Color color,
    bool alignBottom = false,
    bool bold = false,
    bool badge = false,
  }) {
    final double fontSize = math.max(7.0, cellSize * 0.21);
    final TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: color,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final double x = col * cellSize;
    final double y = row * cellSize;
    final double pad = cellSize * 0.04;
    final double left = alignRight
        ? x + cellSize - painter.width - pad
        : x + pad;
    final double top = alignBottom
        ? y + cellSize - painter.height - pad
        : y + pad;
    if (badge) {
      final RRect background = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left - pad * 1.4,
          top - pad * 0.9,
          painter.width + pad * 2.8,
          painter.height + pad * 1.8,
        ),
        Radius.circular(cellSize * 0.08),
      );
      canvas.drawRRect(
        background,
        Paint()..color = palette.surface.withValues(alpha: 0.9),
      );
    }
    painter.paint(canvas, Offset(left, top));
  }

  void _dashedLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint,
    double dash,
    double gap,
  ) {
    final Offset delta = b - a;
    final double length = delta.distance;
    if (length <= 0.01) return;
    final Offset dir = delta / length;
    double distance = 0;
    while (distance < length) {
      final double end = math.min(distance + dash, length);
      canvas.drawLine(a + dir * distance, a + dir * end, paint);
      distance = end + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _VariantOverlayPainter oldDelegate) {
    return oldDelegate.spec != spec ||
        oldDelegate.n != n ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.mirrorAxis != mirrorAxis ||
        !identical(oldDelegate.palette, palette);
  }
}
