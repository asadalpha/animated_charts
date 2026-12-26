import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/bounds.dart';
import '../../core/chart_data.dart';
import '../../core/curves.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../core/scales.dart';
import '../../core/ticks.dart';
import '../../interaction/chart_legend.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// A single X/Y coordinate (with optional bubble [radius]) in [ScatterChart].
@immutable
class ScatterPoint {
  /// Creates a scatter/bubble data point.
  const ScatterPoint({
    required this.x,
    required this.y,
    this.radius = 6.0,
    this.label,
  });

  /// Horizontal domain coordinate.
  final double x;

  /// Vertical domain coordinate.
  final double y;

  /// Bubble marker radius in logical pixels.
  final double radius;

  /// Optional point name displayed in the tooltip header.
  final String? label;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ScatterPoint &&
            other.x == x &&
            other.y == y &&
            other.radius == radius &&
            other.label == label;
  }

  @override
  int get hashCode => Object.hash(x, y, radius, label);
}

/// A named series of [ScatterPoint] values in [ScatterChart].
@immutable
class ScatterSeries {
  /// Creates a scatter series.
  const ScatterSeries({
    required this.id,
    required this.label,
    required this.points,
    this.color,
  });

  /// Stable unique identifier.
  final String id;

  /// Legend and tooltip series label.
  final String label;

  /// Points belonging to this series.
  final List<ScatterPoint> points;

  /// Optional explicit color overriding the active palette.
  final Color? color;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ScatterSeries &&
            other.id == id &&
            other.label == label &&
            other.color == color &&
            listEquals(other.points, points);
  }

  @override
  int get hashCode => Object.hash(id, label, color, Object.hashAll(points));
}

/// Animated multi-series scatter and bubble chart with auto X/Y nice ticks,
/// nearest-point hover/tap tooltips, and interactive legend toggling.
class ScatterChart extends StatefulWidget {
  /// Creates a scatter/bubble chart.
  const ScatterChart({
    required this.series,
    this.insets = const ChartInsets(top: 14, right: 16, bottom: 28, left: 46),
    this.showLegend = false,
    this.showTooltip = true,
    this.interactive = true,
    this.valueFormatter,
    this.tooltipBuilder,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Scatter series plotted on the coordinate plane.
  final List<ScatterSeries> series;

  /// Reserved padding around the plot area.
  final ChartInsets insets;

  /// Shows an interactive legend allowing series toggling.
  final bool showLegend;

  /// Shows a floating tooltip when hovering or tapping near a point.
  final bool showTooltip;

  /// Enables hover and tap inspection.
  final bool interactive;

  /// Optional numeric formatter for axis ticks and tooltips.
  final ChartValueFormatter? valueFormatter;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<ScatterChart> createState() => _ScatterChartState();
}

class _ScatterChartState extends State<ScatterChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final Set<String> _hiddenIds = <String>{};
  final ValueNotifier<({int seriesIdx, int pointIdx})?> _active =
      ValueNotifier<({int seriesIdx, int pointIdx})?>(null);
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
  void didUpdateWidget(ScatterChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.series, widget.series)) {
      if (shouldAnimateChart(context, widget.animation)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _active.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<ScatterSeries> get _visible =>
      widget.series.where((s) => !_hiddenIds.contains(s.id)).toList();

  void _toggle(String id) {
    setState(() {
      if (_hiddenIds.contains(id)) {
        _hiddenIds.remove(id);
      } else if (_hiddenIds.length < widget.series.length - 1) {
        _hiddenIds.add(id);
      }
      _active.value = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final visible = _visible;
    final formatter = widget.valueFormatter ?? defaultChartValueFormatter;

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;
    for (final s in visible) {
      for (final p in s.points) {
        minX = math.min(minX, p.x);
        maxX = math.max(maxX, p.x);
        minY = math.min(minY, p.y);
        maxY = math.max(maxY, p.y);
      }
    }
    if (!minX.isFinite) {
      minX = 0;
      maxX = 10;
      minY = 0;
      maxY = 10;
    }

    final chartArea = Semantics(
      label: widget.semanticLabel ?? 'Scatter chart (${visible.length} series)',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 340,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 240,
          );
          final plotRect = widget.insets.deflateSize(size);
          final niceX = computeNiceTicks(minX, maxX, targetCount: 5);
          final niceY = computeNiceTicks(minY, maxY, targetCount: 5);
          final xScale = LinearScale(
            domainMin: niceX.min,
            domainMax: niceX.max,
            rangeMin: plotRect.left,
            rangeMax: plotRect.right,
          );
          final yScale = LinearScale(
            domainMin: niceY.min,
            domainMax: niceY.max,
            rangeMin: plotRect.bottom,
            rangeMax: plotRect.top,
          );

          ({int seriesIdx, int pointIdx})? findNearest(Offset pos) {
            ({int seriesIdx, int pointIdx})? best;
            var bestDist2 = 34.0 * 34.0;
            for (var sIdx = 0; sIdx < visible.length; sIdx++) {
              final pts = visible[sIdx].points;
              for (var pIdx = 0; pIdx < pts.length; pIdx++) {
                final dx = xScale.scale(pts[pIdx].x) - pos.dx;
                final dy = yScale.scale(pts[pIdx].y) - pos.dy;
                final d2 = dx * dx + dy * dy;
                if (d2 < bestDist2) {
                  bestDist2 = d2;
                  best = (seriesIdx: sIdx, pointIdx: pIdx);
                }
              }
            }
            return best;
          }

          void updateAt(Offset pos) {
            final next = findNearest(pos);
            if (next != _active.value) _active.value = next;
          }

          ChartTooltipData? buildTooltip(
            ({int seriesIdx, int pointIdx})? sel,
          ) {
            if (sel == null || sel.seriesIdx >= visible.length) return null;
            final s = visible[sel.seriesIdx];
            if (sel.pointIdx >= s.points.length) return null;
            final pt = s.points[sel.pointIdx];
            final origIdx = widget.series.indexOf(s);
            final color = theme.resolveColor(origIdx, override: s.color);
            return ChartTooltipData(
              index: sel.pointIdx,
              title: pt.label ?? s.label,
              entries: [
                ChartTooltipEntry(
                  label: 'X / Y',
                  valueText: '${formatter(pt.x)} / ${formatter(pt.y)}',
                  color: color,
                ),
              ],
              anchor: Offset(xScale.scale(pt.x), yScale.scale(pt.y)),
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
                  onExit:
                      widget.interactive ? (_) => _active.value = null : null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: widget.interactive
                        ? (d) => updateAt(d.localPosition)
                        : null,
                    onTapUp:
                        widget.interactive ? (_) => _active.value = null : null,
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_controller, _active]),
                        builder: (context, _) {
                          return CustomPaint(
                            size: size,
                            painter: _ScatterPainter(
                              allSeries: widget.series,
                              visibleSeries: visible,
                              plotRect: plotRect,
                              xTicks: niceX.ticks,
                              yTicks: niceY.ticks,
                              xScale: xScale,
                              yScale: yScale,
                              formatter: formatter,
                              progress: animCurve.transform(_controller.value),
                              active: _active.value,
                              theme: theme,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.showTooltip)
                  ValueListenableBuilder<({int seriesIdx, int pointIdx})?>(
                    valueListenable: _active,
                    builder: (context, sel, _) {
                      final tip = buildTooltip(sel);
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

    if (!widget.showLegend) return chartArea;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Expanded(child: chartArea),
        const SizedBox(height: 10),
        ChartLegend(
          items: [
            for (var i = 0; i < widget.series.length; i++)
              ChartLegendItem(
                id: widget.series[i].id,
                label: widget.series[i].label,
                color: theme.resolveColor(i, override: widget.series[i].color),
                active: !_hiddenIds.contains(widget.series[i].id),
              ),
          ],
          onToggle: _toggle,
        ),
      ],
    );
  }
}

class _ScatterPainter extends CustomPainter {
  const _ScatterPainter({
    required this.allSeries,
    required this.visibleSeries,
    required this.plotRect,
    required this.xTicks,
    required this.yTicks,
    required this.xScale,
    required this.yScale,
    required this.formatter,
    required this.progress,
    required this.active,
    required this.theme,
  });

  final List<ScatterSeries> allSeries;
  final List<ScatterSeries> visibleSeries;
  final Rect plotRect;
  final List<double> xTicks;
  final List<double> yTicks;
  final LinearScale xScale;
  final LinearScale yScale;
  final ChartValueFormatter formatter;
  final double progress;
  final ({int seriesIdx, int pointIdx})? active;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = theme.gridColor
      ..strokeWidth = 1;

    for (final yTick in yTicks) {
      final y = yScale.scale(yTick);
      drawDashedLine(
        canvas,
        Offset(plotRect.left, y),
        Offset(plotRect.right, y),
        gridPaint,
      );
      final p = sharedChartTextCache.obtain(
        formatter(yTick),
        theme.labelTextStyle,
      );
      p.paint(canvas, Offset(plotRect.left - p.width - 8, y - p.height * 0.5));
    }

    for (final xTick in xTicks) {
      final x = xScale.scale(xTick);
      drawDashedLine(
        canvas,
        Offset(x, plotRect.top),
        Offset(x, plotRect.bottom),
        gridPaint,
      );
      final p = sharedChartTextCache.obtain(
        formatter(xTick),
        theme.labelTextStyle,
      );
      p.paint(canvas, Offset(x - p.width * 0.5, plotRect.bottom + 8));
    }

    final fillPaint = Paint();
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (var sIdx = 0; sIdx < visibleSeries.length; sIdx++) {
      final s = visibleSeries[sIdx];
      final origIdx = allSeries.indexOf(s);
      final color = theme.resolveColor(origIdx, override: s.color);
      for (var pIdx = 0; pIdx < s.points.length; pIdx++) {
        final pt = s.points[pIdx];
        final isSelected =
            active?.seriesIdx == sIdx && active?.pointIdx == pIdx;
        final cx = xScale.scale(pt.x);
        final cy = yScale.scale(pt.y);
        final r = pt.radius * progress;

        if (isSelected) {
          canvas.drawCircle(
            Offset(cx, cy),
            r + 6,
            Paint()..color = applyOpacity(color, 0.24),
          );
        }
        fillPaint.color = applyOpacity(color, isSelected ? 0.9 : 0.62);
        strokePaint.color = color;
        canvas
          ..drawCircle(Offset(cx, cy), r, fillPaint)
          ..drawCircle(Offset(cx, cy), r, strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(_ScatterPainter old) {
    return old.progress != progress ||
        old.active != active ||
        old.plotRect != plotRect ||
        old.theme != theme ||
        !listEquals(old.visibleSeries, visibleSeries);
  }
}
