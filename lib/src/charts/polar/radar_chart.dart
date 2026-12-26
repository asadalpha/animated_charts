import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/chart_data.dart';
import '../../core/curves.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_legend.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// Animated multi-series spider/web radar chart with concentric rings,
/// vertex scrubbing, interactive legend toggling, and optional glow.
class RadarChart extends StatefulWidget {
  /// Creates a radar chart.
  const RadarChart({
    required this.labels,
    required this.series,
    this.maxValue,
    this.ringCount = 4,
    this.polygonGrid = true,
    this.fillOpacity = 0.22,
    this.showDots = true,
    this.showLegend = false,
    this.showTooltip = true,
    this.interactive = true,
    this.tooltipBuilder,
    this.valueFormatter,
    this.onActiveIndexChanged,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Axis labels evenly arranged around the perimeter (3+ recommended).
  final List<String> labels;

  /// Data series plotted as filled polygons aligned with [labels].
  final List<ChartSeries> series;

  /// Optional explicit outer maximum value; auto-computed from data if null.
  final double? maxValue;

  /// Number of concentric grid rings.
  final int ringCount;

  /// Uses polygonal rings when `true`, circular rings when `false`.
  final bool polygonGrid;

  /// Opacity applied inside each series polygon fill.
  final double fillOpacity;

  /// Draws circular vertex markers on each spoke.
  final bool showDots;

  /// Displays an interactive legend allowing series toggling.
  final bool showLegend;

  /// Shows a floating tooltip near the hovered/tapped axis vertex.
  final bool showTooltip;

  /// Enables hover and tap vertex inspection.
  final bool interactive;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Optional numeric formatter for tooltips.
  final ChartValueFormatter? valueFormatter;

  /// Callback fired when the active axis index changes.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<RadarChart> createState() => _RadarChartState();
}

class _RadarChartState extends State<RadarChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final ChartHapticController _haptics = ChartHapticController();
  final Set<String> _hiddenIds = <String>{};
  final ValueNotifier<int?> _activeIndex = ValueNotifier<int?>(null);
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animation.duration ?? const Duration(milliseconds: 650),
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
  void didUpdateWidget(RadarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.series, widget.series) ||
        !listEquals(oldWidget.labels, widget.labels)) {
      if (shouldAnimateChart(context, widget.animation)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _activeIndex.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<ChartSeries> get _visibleSeries =>
      widget.series.where((s) => !_hiddenIds.contains(s.id)).toList();

  void _toggleSeries(String id) {
    setState(() {
      if (_hiddenIds.contains(id)) {
        _hiddenIds.remove(id);
      } else if (_hiddenIds.length < widget.series.length - 1) {
        _hiddenIds.add(id);
      }
    });
    if (shouldAnimateChart(context, widget.animation)) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final visible = _visibleSeries;
    final axisCount = widget.labels.length;

    var resolvedMax = widget.maxValue ?? 0.0;
    if (widget.maxValue == null) {
      for (final s in visible) {
        for (final v in s.values) {
          if (v.isFinite && v > resolvedMax) resolvedMax = v;
        }
      }
      if (resolvedMax <= 0) resolvedMax = 100;
    }

    final chartArea = Semantics(
      label: widget.semanticLabel ?? 'Radar chart with $axisCount axes',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 260,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 240,
          );
          final center = Offset(size.width * 0.5, size.height * 0.5);
          final radius =
              math.max(16.0, math.min(size.width, size.height) * 0.5 - 32);

          double angleOf(int i) =>
              -math.pi / 2 + (i / math.max(1, axisCount)) * math.pi * 2;

          int? hitTestAxis(Offset pos) {
            if (axisCount < 3) return null;
            final dx = pos.dx - center.dx;
            final dy = pos.dy - center.dy;
            if (dx * dx + dy * dy > (radius + 26) * (radius + 26)) return null;
            var angle = math.atan2(dy, dx) + math.pi / 2;
            while (angle < 0) {
              angle += math.pi * 2;
            }
            final sector = (math.pi * 2) / axisCount;
            return ((angle + sector * 0.5) / sector).floor() % axisCount;
          }

          void updateAt(Offset pos) {
            final idx = hitTestAxis(pos);
            _haptics.notifyIndexChanged(idx, enabled: theme.enableHaptics);
            if (idx != _activeIndex.value) {
              _activeIndex.value = idx;
              widget.onActiveIndexChanged?.call(idx);
            }
          }

          void clear() {
            _haptics.reset();
            if (_activeIndex.value != null) {
              _activeIndex.value = null;
              widget.onActiveIndexChanged?.call(null);
            }
          }

          ChartTooltipData? buildTooltip(int? idx) {
            if (idx == null || idx >= axisCount || visible.isEmpty) return null;
            final formatter =
                widget.valueFormatter ?? defaultChartValueFormatter;
            final entries = <ChartTooltipEntry>[];
            for (final s in visible) {
              if (idx >= s.values.length) continue;
              final origIdx = widget.series.indexOf(s);
              entries.add(
                ChartTooltipEntry(
                  label: s.label,
                  valueText: formatter(s.values[idx]),
                  color: theme.resolveColor(origIdx, override: s.color),
                ),
              );
            }
            if (entries.isEmpty) return null;
            final a = angleOf(idx);
            return ChartTooltipData(
              index: idx,
              title: widget.labels[idx],
              entries: entries,
              anchor: Offset(
                center.dx + math.cos(a) * radius * 0.65,
                center.dy + math.sin(a) * radius * 0.65,
              ),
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
                        animation:
                            Listenable.merge([_controller, _activeIndex]),
                        builder: (context, _) {
                          return CustomPaint(
                            size: size,
                            painter: _RadarChartPainter(
                              allSeries: widget.series,
                              visibleSeries: visible,
                              labels: widget.labels,
                              maxValue: resolvedMax,
                              ringCount: widget.ringCount,
                              polygonGrid: widget.polygonGrid,
                              fillOpacity: widget.fillOpacity,
                              showDots: widget.showDots,
                              center: center,
                              radius: radius,
                              progress: animCurve.transform(_controller.value),
                              activeIndex: _activeIndex.value,
                              theme: theme,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.showTooltip)
                  ValueListenableBuilder<int?>(
                    valueListenable: _activeIndex,
                    builder: (context, activeIdx, _) {
                      final tip = buildTooltip(activeIdx);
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
        const SizedBox(height: 8),
        ChartLegend(
          alignment: WrapAlignment.center,
          items: [
            for (var i = 0; i < widget.series.length; i++)
              ChartLegendItem(
                id: widget.series[i].id,
                label: widget.series[i].label,
                color: theme.resolveColor(i, override: widget.series[i].color),
                active: !_hiddenIds.contains(widget.series[i].id),
              ),
          ],
          onToggle: _toggleSeries,
        ),
      ],
    );
  }
}

class _RadarChartPainter extends CustomPainter {
  const _RadarChartPainter({
    required this.allSeries,
    required this.visibleSeries,
    required this.labels,
    required this.maxValue,
    required this.ringCount,
    required this.polygonGrid,
    required this.fillOpacity,
    required this.showDots,
    required this.center,
    required this.radius,
    required this.progress,
    required this.activeIndex,
    required this.theme,
  });

  final List<ChartSeries> allSeries;
  final List<ChartSeries> visibleSeries;
  final List<String> labels;
  final double maxValue;
  final int ringCount;
  final bool polygonGrid;
  final double fillOpacity;
  final bool showDots;
  final Offset center;
  final double radius;
  final double progress;
  final int? activeIndex;
  final ChartThemeData theme;

  double _angleOf(int i) =>
      -math.pi / 2 + (i / math.max(1, labels.length)) * math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final n = labels.length;
    if (n < 3) return;

    final gridPaint = Paint()
      ..color = theme.gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Concentric rings.
    for (var r = 1; r <= ringCount; r++) {
      final rr = radius * (r / ringCount);
      if (polygonGrid) {
        final path = Path();
        for (var i = 0; i < n; i++) {
          final a = _angleOf(i);
          final p = Offset(
            center.dx + math.cos(a) * rr,
            center.dy + math.sin(a) * rr,
          );
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        path.close();
        canvas.drawPath(path, gridPaint);
      } else {
        canvas.drawCircle(center, rr, gridPaint);
      }
    }

    // Radial spokes + perimeter labels.
    for (var i = 0; i < n; i++) {
      final a = _angleOf(i);
      final end = Offset(
        center.dx + math.cos(a) * radius,
        center.dy + math.sin(a) * radius,
      );
      final isHighlighted = activeIndex == i;
      canvas.drawLine(
        center,
        end,
        isHighlighted
            ? (Paint()
              ..color = applyOpacity(theme.crosshairColor, 0.7)
              ..strokeWidth = 1.6)
            : gridPaint,
      );

      final labelPainter = sharedChartTextCache.obtain(
        labels[i],
        isHighlighted
            ? theme.valueTextStyle.copyWith(fontSize: 11)
            : theme.labelTextStyle,
      );
      final labelRadius = radius + 14;
      final lx = center.dx + math.cos(a) * labelRadius;
      final ly = center.dy + math.sin(a) * labelRadius;
      labelPainter.paint(
        canvas,
        Offset(lx - labelPainter.width * 0.5, ly - labelPainter.height * 0.5),
      );
    }

    // Series polygons.
    final ringDotPaint = Paint()
      ..color = theme.tooltipBackground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    for (final s in visibleSeries) {
      final origIndex = allSeries.indexOf(s);
      final color = theme.resolveColor(origIndex, override: s.color);
      final pts = <Offset>[];
      final path = Path();

      for (var i = 0; i < n; i++) {
        final v = i < s.values.length ? s.values[i] : 0.0;
        final ratio = (v / maxValue).clamp(0.0, 1.0) * progress;
        final a = _angleOf(i);
        final pt = Offset(
          center.dx + math.cos(a) * radius * ratio,
          center.dy + math.sin(a) * radius * ratio,
        );
        pts.add(pt);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();

      canvas.drawPath(path, Paint()..color = applyOpacity(color, fillOpacity));
      if (s.glow) {
        drawSoftGlowPath(canvas, path, color, s.strokeWidth, sigma: 4.5);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = s.strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );

      if (showDots) {
        final dotPaint = Paint()..color = color;
        for (var i = 0; i < pts.length; i++) {
          final active = activeIndex == i;
          if (active) {
            canvas.drawCircle(
              pts[i],
              8,
              Paint()..color = applyOpacity(color, 0.24),
            );
          }
          canvas
            ..drawCircle(pts[i], active ? 4.5 : 3.2, dotPaint)
            ..drawCircle(pts[i], active ? 4.5 : 3.2, ringDotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RadarChartPainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.maxValue != maxValue ||
        old.radius != radius ||
        old.theme != theme ||
        !listEquals(old.visibleSeries, visibleSeries) ||
        !listEquals(old.labels, labels);
  }
}
