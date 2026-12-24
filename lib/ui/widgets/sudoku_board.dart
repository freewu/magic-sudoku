import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sudoku/sudoku_data.dart';
import '../../sudoku/sudoku_logic.dart';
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

  @override
  Widget build(BuildContext context) {
    final GridSize size = state.size;
    final int n = size.size;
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
                    for (int r = 0; r < n; r++)
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            for (int c = 0; c < n; c++)
                              Expanded(
                                child: _BoardCell(
                                  state: state,
                                  r: r,
                                  c: c,
                                  cellSize: cellSize,
                                  isSelected: selected == (r, c),
                                  isConflict: conflicts.contains(r * n + c),
                                  isHint: hintIndex == r * n + c,
                                  highlight: _highlightFor(r, c),
                                  onTap: () => onTapCell(r, c),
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
      final bool sameRow = sel.$1 == r;
      final bool sameCol = sel.$2 == c;
      final bool sameBox =
          sel.$1 ~/ size.boxRows == r ~/ size.boxRows &&
          sel.$2 ~/ size.boxCols == c ~/ size.boxCols;
      if (sameRow || sameCol || sameBox) {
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
  final VoidCallback onTap;

  bool get _isGiven => isGiven(state, r, c);

  Color _background(GridSize size) {
    if (isConflict) return AppColors.error.withValues(alpha: 0.18);
    if (isSelected) return AppColors.primary.withValues(alpha: 0.22);
    if (isHint) return AppColors.tertiary.withValues(alpha: 0.22);
    if (highlight == _CellHighlight.sameDigit) {
      return AppColors.secondary.withValues(alpha: 0.16);
    }
    if (highlight == _CellHighlight.peer) {
      return AppColors.primary.withValues(alpha: 0.07);
    }
    final bool alternate = (r ~/ size.boxRows + c ~/ size.boxCols).isOdd;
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
                : AppColors.primary,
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
          border: isSelected
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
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
  });

  final GridSize size;
  final double cellSize;
  final Color lineColor;
  final Color boxColor;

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
      final bool isBoxRow = i % size.boxRows == 0;
      final Paint paint = isBoxRow ? thick : thin;
      final double offset = i * cellSize;
      canvas.drawLine(Offset(0, offset), Offset(width, offset), paint);
      final bool isBoxCol = i % size.boxCols == 0;
      final Paint vPaint = isBoxCol ? thick : thin;
      canvas.drawLine(Offset(offset, 0), Offset(offset, width), vPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridLinesPainter oldDelegate) {
    return oldDelegate.size != size ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.boxColor != boxColor;
  }
}
