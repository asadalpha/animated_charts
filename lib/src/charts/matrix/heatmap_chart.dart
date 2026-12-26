import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/chart_data.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// Animated 2D matrix heatmap / activity grid deriving its intensity ramp
/// automatically from the active [ChartProvider] palette.
class HeatmapChart extends StatefulWidget {
  /// Creates a heatmap chart.
  const HeatmapChart({
    required this.values,
    this.rowLabels = const [],
    this.columnLabels = const [],
    this.baseColor,
    this.emptyColor,
    this.cellRadius = 4.0,
    this.cellGap = 3.0,
    this.showValues = false,
    this.showTooltip = true,
    this.interactive = true,
    this.valueFormatter,
    this.tooltipBuilder,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// 2D matrix of numeric intensities indexed as `values[row][col]`.
  final List<List<double>> values;

  /// Optional labels displayed down the left edge.
  final List<String> rowLabels;

  /// Optional labels displayed along the bottom edge.
  final List<String> columnLabels;

  /// High-intensity color (defaults to the active palette's primary color).
  final Color? baseColor;

  /// Low/zero-intensity cell color (defaults to `theme.gridColor`).
  final Color? emptyColor;

  /// Corner radius for each cell.
  final double cellRadius;

  /// Gap in pixels between neighboring cells.
  final double cellGap;

  /// Displays compact numeric values inside cells when space allows.
  final bool showValues;

  /// Shows a floating tooltip on cell hover or tap.
  final bool showTooltip;

  /// Enables pointer inspection.
  final bool interactive;

  /// Optional value formatter for tooltips and inline cell text.
  final ChartValueFormatter? valueFormatter;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<HeatmapChart> createState() => _HeatmapChartState();
}

class _HeatmapChartState extends State<HeatmapChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final ChartHapticController _haptics = ChartHapticController();
  final ValueNotifier<({int row, int col})?> _activeCell =
      ValueNotifier<({int row, int col})?>(null);
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animation.duration ?? const Duration(milliseconds: 600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final theme = ChartProvider.of(context);
    _controller.duration = widget.animation.duration ?? theme.animationDuration;
    if (!_hasStarted) {
      _hasStarted = true;
      if (shouldAnimateChart(context, widget.animation)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void didUpdateWidget(HeatmapChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.values, widget.values)) {
      if (shouldAnimateChart(context, widget.animation)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _activeCell.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final rows = widget.values.length;
    final cols = widget.values.fold<int>(
      0,
      (prev, r) => math.max(prev, r.length),
    );

    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    for (final row in widget.values) {
      for (final v in row) {
        if (!v.isFinite) continue;
        minVal = math.min(minVal, v);
        maxVal = math.max(maxVal, v);
      }
    }
    if (!minVal.isFinite || !maxVal.isFinite) {
      minVal = 0;
      maxVal = 1;
    }

    final primary = widget.baseColor ?? theme.resolveColor(0);
    final lowColor = widget.emptyColor ?? theme.gridColor;
    final leftPad = widget.rowLabels.isNotEmpty ? 42.0 : 4.0;
    final bottomPad = widget.columnLabels.isNotEmpty ? 22.0 : 4.0;

    return Semantics(
      label: widget.semanticLabel ?? 'Heatmap chart ($rows rows x $cols cols)',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 200,
          );
          final gridRect = Rect.fromLTRB(
            leftPad,
            4,
            math.max(leftPad + 1, size.width - 4),
            math.max(5, size.height - bottomPad),
          );
          final cellW = cols <= 0
              ? 0.0
              : (gridRect.width - widget.cellGap * (cols - 1)) / cols;
          final cellH = rows <= 0
              ? 0.0
              : (gridRect.height - widget.cellGap * (rows - 1)) / rows;

          ({int row, int col})? hitTest(Offset pos) {
            if (rows == 0 || cols == 0 || !gridRect.contains(pos)) return null;
            final col = ((pos.dx - gridRect.left) / (cellW + widget.cellGap))
                .floor()
                .clamp(0, cols - 1);
            final row = ((pos.dy - gridRect.top) / (cellH + widget.cellGap))
                .floor()
                .clamp(0, rows - 1);
            if (col >= widget.values[row].length) return null;
            return (row: row, col: col);
          }

          void updateAt(Offset pos) {
            final cell = hitTest(pos);
            _haptics.notifyIndexChanged(
              cell == null ? null : cell.row * cols + cell.col,
              enabled: theme.enableHaptics,
            );
            if (cell != _activeCell.value) {
              _activeCell.value = cell;
            }
          }

          void clear() {
            _haptics.reset();
            if (_activeCell.value != null) _activeCell.value = null;
          }

          ChartTooltipData? buildTooltip(({int row, int col})? cell) {
            if (cell == null) return null;
            final v = widget.values[cell.row][cell.col];
            final formatter =
                widget.valueFormatter ?? defaultChartValueFormatter;
            final rLabel = cell.row < widget.rowLabels.length
                ? widget.rowLabels[cell.row]
                : 'Row ${cell.row + 1}';
            final cLabel = cell.col < widget.columnLabels.length
                ? widget.columnLabels[cell.col]
                : 'Col ${cell.col + 1}';
            final anchor = Offset(
              gridRect.left + cell.col * (cellW + widget.cellGap) + cellW * 0.5,
              gridRect.top + cell.row * (cellH + widget.cellGap),
            );
            final span = (maxVal - minVal).abs() < 1e-9 ? 1.0 : maxVal - minVal;
            final t = ((v - minVal) / span).clamp(0.0, 1.0);
            return ChartTooltipData(
              index: cell.row * cols + cell.col,
              title: '$rLabel · $cLabel',
              entries: [
                ChartTooltipEntry(
                  label: 'Value',
                  valueText: formatter(v),
                  color: Color.lerp(lowColor, primary, t) ?? primary,
                ),
              ],
              anchor: anchor,
            );
          }

          return SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                MouseRegion(
                  onHover: widget.interactive
                      ? (e) => updateAt(e.localPosition)
                      : null,
                  onExit: widget.interactive ? (_) => clear() : null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: widget.interactive
                        ? (d) => updateAt(d.localPosition)
                        : null,
                    onTapUp: widget.interactive ? (_) => clear() : null,
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_controller, _activeCell]),
                        builder: (context, _) {
                          return CustomPaint(
                            size: size,
                            painter: _HeatmapPainter(
                              values: widget.values,
                              rowLabels: widget.rowLabels,
                              columnLabels: widget.columnLabels,
                              gridRect: gridRect,
                              rows: rows,
                              cols: cols,
                              cellW: cellW,
                              cellH: cellH,
                              cellGap: widget.cellGap,
                              cellRadius: widget.cellRadius,
                              minVal: minVal,
                              maxVal: maxVal,
                              lowColor: lowColor,
                              highColor: primary,
                              showValues: widget.showValues,
                              valueFormatter: widget.valueFormatter ??
                                  defaultChartValueFormatter,
                              progress: animCurve.transform(_controller.value),
                              activeCell: _activeCell.value,
                              theme: theme,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.showTooltip)
                  ValueListenableBuilder<({int row, int col})?>(
                    valueListenable: _activeCell,
                    builder: (context, cell, _) {
                      final tip = buildTooltip(cell);
                      if (tip == null) return const SizedBox.shrink();
                      return FloatingChartTooltip(
                        data: tip,
                        containerSize: size,
                        builder: widget.tooltipBuilder,
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  const _HeatmapPainter({
    required this.values,
    required this.rowLabels,
    required this.columnLabels,
    required this.gridRect,
    required this.rows,
    required this.cols,
    required this.cellW,
    required this.cellH,
    required this.cellGap,
    required this.cellRadius,
    required this.minVal,
    required this.maxVal,
    required this.lowColor,
    required this.highColor,
    required this.showValues,
    required this.valueFormatter,
    required this.progress,
    required this.activeCell,
    required this.theme,
  });

  final List<List<double>> values;
  final List<String> rowLabels;
  final List<String> columnLabels;
  final Rect gridRect;
  final int rows;
  final int cols;
  final double cellW;
  final double cellH;
  final double cellGap;
  final double cellRadius;
  final double minVal;
  final double maxVal;
  final Color lowColor;
  final Color highColor;
  final bool showValues;
  final ChartValueFormatter valueFormatter;
  final double progress;
  final ({int row, int col})? activeCell;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows == 0 || cols == 0) return;

    final span = (maxVal - minVal).abs() < 1e-9 ? 1.0 : maxVal - minVal;
    final totalCells = math.max(1, rows * cols);
    final fillPaint = Paint();
    final borderPaint = Paint()
      ..color = theme.valueTextStyle.color ?? const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var r = 0; r < rows; r++) {
      final y = gridRect.top + r * (cellH + cellGap);
      if (r < rowLabels.length) {
        final p = sharedChartTextCache.obtain(
          rowLabels[r],
          theme.labelTextStyle,
        );
        p.paint(canvas,
            Offset(gridRect.left - p.width - 8, y + (cellH - p.height) * 0.5));
      }

      for (var c = 0; c < values[r].length; c++) {
        final x = gridRect.left + c * (cellW + cellGap);
        final v = values[r][c];
        final t = ((v - minVal) / span).clamp(0.0, 1.0);
        final cellIndex = r * cols + c;
        final reveal =
            ((progress * 1.4) - (cellIndex / totalCells) * 0.4).clamp(0.0, 1.0);
        final baseColor = Color.lerp(lowColor, highColor, t) ?? highColor;
        fillPaint.color = applyOpacity(baseColor, reveal);

        final rect =
            Rect.fromLTWH(x, y, math.max(0, cellW), math.max(0, cellH));
        final rrect = RRect.fromRectAndRadius(
          rect,
          Radius.circular(math.min(cellRadius, math.min(cellW, cellH) * 0.35)),
        );
        canvas.drawRRect(rrect, fillPaint);

        if (activeCell?.row == r && activeCell?.col == c) {
          canvas.drawRRect(rrect, borderPaint);
        }

        if (showValues && cellW > 26 && cellH > 18 && reveal > 0.7) {
          final txt = sharedChartTextCache.obtain(
            valueFormatter(v),
            theme.labelTextStyle.copyWith(
              fontSize: 10,
              color: t > 0.55 ? Colors.white : theme.valueTextStyle.color,
            ),
          );
          txt.paint(
            canvas,
            Offset(
                x + (cellW - txt.width) * 0.5, y + (cellH - txt.height) * 0.5),
          );
        }
      }
    }

    // Column labels along bottom edge.
    for (var c = 0; c < columnLabels.length && c < cols; c++) {
      final x = gridRect.left + c * (cellW + cellGap) + cellW * 0.5;
      final p = sharedChartTextCache.obtain(
        columnLabels[c],
        theme.labelTextStyle,
      );
      p.paint(canvas, Offset(x - p.width * 0.5, gridRect.bottom + 6));
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter old) {
    return old.progress != progress ||
        old.activeCell != activeCell ||
        old.gridRect != gridRect ||
        old.theme != theme ||
        !identical(old.values, values);
  }
}
