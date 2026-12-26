import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/bounds.dart';
import '../../core/chart_data.dart';
import '../../core/curves.dart';
import '../../core/formatters.dart';
import '../../core/scales.dart';
import '../../core/ticks.dart';
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_legend.dart';
import '../../interaction/chart_scrubber.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';
import 'cartesian_axes.dart';

/// Animated, touch-scrubbable single or multi-series line chart.
class LineChart extends StatefulWidget {
  /// Creates a line chart.
  const LineChart({
    required this.series,
    this.labels = const [],
    this.curve = ChartCurve.smooth,
    this.xAxis = const ChartAxisConfig(showGrid: false),
    this.yAxis = const ChartAxisConfig(),
    this.referenceLines = const [],
    this.insets = const ChartInsets(top: 16, right: 16, bottom: 28, left: 46),
    this.includeZero = false,
    this.interactive = true,
    this.showLegend = false,
    this.showTooltip = true,
    this.tooltipBuilder,
    this.valueFormatter,
    this.onActiveIndexChanged,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Convenience constructor for plotting a single series without manually
  /// constructing a [ChartSeries] list.
  ///
  /// ```dart
  /// LineChart.single(
  ///   values: const [120, 180, 165, 240, 290],
  ///   labels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
  ///   glow: true,
  /// )
  /// ```
  factory LineChart.single({
    required List<double> values,
    String label = 'Value',
    List<String> labels = const [],
    Color? color,
    double strokeWidth = 2.5,
    bool dashed = false,
    bool showDots = false,
    bool glow = false,
    ChartCurve curve = ChartCurve.smooth,
    ChartAxisConfig xAxis = const ChartAxisConfig(showGrid: false),
    ChartAxisConfig yAxis = const ChartAxisConfig(),
    List<ReferenceLine> referenceLines = const [],
    ChartInsets insets =
        const ChartInsets(top: 16, right: 16, bottom: 28, left: 46),
    bool includeZero = false,
    bool interactive = true,
    bool showLegend = false,
    bool showTooltip = true,
    ChartTooltipBuilder? tooltipBuilder,
    ChartValueFormatter? valueFormatter,
    ValueChanged<int?>? onActiveIndexChanged,
    ChartAnimationConfig animation = const ChartAnimationConfig(),
    String? semanticLabel,
    Key? key,
  }) {
    return LineChart(
      series: [
        ChartSeries(
          id: 'default',
          label: label,
          values: values,
          color: color,
          strokeWidth: strokeWidth,
          dashed: dashed,
          showDots: showDots,
          glow: glow,
        ),
      ],
      labels: labels,
      curve: curve,
      xAxis: xAxis,
      yAxis: yAxis,
      referenceLines: referenceLines,
      insets: insets,
      includeZero: includeZero,
      interactive: interactive,
      showLegend: showLegend,
      showTooltip: showTooltip,
      tooltipBuilder: tooltipBuilder,
      valueFormatter: valueFormatter,
      onActiveIndexChanged: onActiveIndexChanged,
      animation: animation,
      semanticLabel: semanticLabel,
      key: key,
    );
  }

  /// Series plotted on the chart.
  final List<ChartSeries> series;

  /// Optional X-axis category labels aligned with series indices.
  final List<String> labels;

  /// Interpolation curve style.
  final ChartCurve curve;

  /// X-axis configuration.
  final ChartAxisConfig xAxis;

  /// Y-axis configuration.
  final ChartAxisConfig yAxis;

  /// Optional horizontal threshold lines.
  final List<ReferenceLine> referenceLines;

  /// Reserved padding around the plot area for axis labels.
  final ChartInsets insets;

  /// Forces `0` to be included in the Y domain.
  final bool includeZero;

  /// Enables tap, drag scrubbing, and desktop hover interactions.
  final bool interactive;

  /// Displays an interactive legend allowing series toggling.
  final bool showLegend;

  /// Shows the floating tooltip while scrubbing.
  final bool showTooltip;

  /// Optional custom tooltip widget builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Optional numeric value formatter for tooltips.
  final ChartValueFormatter? valueFormatter;

  /// Callback fired when the active scrubbed index changes.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility description exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final ChartHapticController _haptics = ChartHapticController();
  final Set<String> _hiddenIds = <String>{};
  final ValueNotifier<int?> _activeIndex = ValueNotifier<int?>(null);
  bool _hasStarted = false;

  // Geometry cache rebuilt only when data, curve, bounds, or plotRect change.
  Object? _cacheKey;
  _LineGeometryCache? _geometry;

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
  void didUpdateWidget(LineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.series, widget.series) ||
        oldWidget.curve != widget.curve) {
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
    final count = maxSeriesLength(visible);
    final effectiveInsets = ChartInsets(
      top: widget.insets.top,
      right: widget.insets.right,
      bottom: widget.xAxis.showLabels ? widget.insets.bottom : 8,
      left: widget.yAxis.showLabels ? widget.insets.left : 12,
    );

    final chartArea = Semantics(
      label: widget.semanticLabel ?? 'Line chart with ${visible.length} series',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220,
          );
          final plotRect = effectiveInsets.deflateSize(size);
          final key = Object.hash(
            Object.hashAll(visible),
            widget.curve,
            widget.includeZero,
            widget.yAxis.tickCount,
            Object.hashAll(widget.referenceLines),
            plotRect,
            theme.seriesColors.hashCode,
          );
          final geom = (_cacheKey == key && _geometry != null)
              ? _geometry!
              : () {
                  final built = _buildLineGeometry(
                    allSeries: widget.series,
                    visibleSeries: visible,
                    curve: widget.curve,
                    includeZero: widget.includeZero,
                    tickCount: widget.yAxis.tickCount,
                    referenceLines: widget.referenceLines,
                    plotRect: plotRect,
                    theme: theme,
                    count: count,
                  );
                  _cacheKey = key;
                  _geometry = built;
                  return built;
                }();

          double xOf(int index) {
            if (count <= 1) return plotRect.center.dx;
            return plotRect.left + (index / (count - 1)) * plotRect.width;
          }

          int nearestIndex(double localX) {
            if (count <= 1 || plotRect.width <= 0) return 0;
            final t = ((localX - plotRect.left) / plotRect.width).clamp(
              0.0,
              1.0,
            );
            return (t * (count - 1)).round().clamp(0, count - 1);
          }

          void updateScrub(Offset localPos) {
            if (count == 0) return;
            final idx = nearestIndex(localPos.dx);
            _haptics.notifyIndexChanged(idx, enabled: theme.enableHaptics);
            if (idx != _activeIndex.value) {
              _activeIndex.value = idx;
              widget.onActiveIndexChanged?.call(idx);
            }
          }

          void endScrub() {
            _haptics.reset();
            if (_activeIndex.value != null) {
              _activeIndex.value = null;
              widget.onActiveIndexChanged?.call(null);
            }
          }

          ChartTooltipData? buildTooltip(int? idx) {
            if (idx == null || idx >= count || visible.isEmpty) return null;
            final formatter = widget.valueFormatter ??
                widget.yAxis.labelFormatter ??
                defaultChartValueFormatter;
            final entries = <ChartTooltipEntry>[];
            var minY = plotRect.bottom;
            for (final item in geom.series) {
              if (idx >= item.points.length) continue;
              final v = item.series.values[idx];
              minY = math.min(minY, item.points[idx].dy);
              entries.add(
                ChartTooltipEntry(
                  label: item.series.label,
                  valueText: formatter(v),
                  color: item.color,
                ),
              );
            }
            if (entries.isEmpty) return null;
            final title =
                idx < widget.labels.length ? widget.labels[idx] : '#${idx + 1}';
            return ChartTooltipData(
              index: idx,
              title: title,
              entries: entries,
              anchor: Offset(xOf(idx), minY),
            );
          }

          return SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ChartScrubber(
                  enabled: widget.interactive && count > 0,
                  onPositionChanged: updateScrub,
                  onScrubEnd: endScrub,
                  child: Stack(
                    children: [
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            final progress =
                                animCurve.transform(_controller.value);
                            return CustomPaint(
                              size: size,
                              isComplex: true,
                              painter: _LineBasePainter(
                                geometry: geom,
                                labels: widget.labels,
                                xAxis: widget.xAxis,
                                yAxis: widget.yAxis,
                                referenceLines: widget.referenceLines,
                                plotRect: plotRect,
                                pointCount: count,
                                progress: progress,
                                theme: theme,
                              ),
                            );
                          },
                        ),
                      ),
                      if (widget.interactive && count > 0)
                        RepaintBoundary(
                          child: IgnorePointer(
                            child: ValueListenableBuilder<int?>(
                              valueListenable: _activeIndex,
                              builder: (context, activeIdx, _) {
                                return CustomPaint(
                                  size: size,
                                  painter: _LineOverlayPainter(
                                    geometry: geom,
                                    plotRect: plotRect,
                                    pointCount: count,
                                    activeIndex: activeIdx,
                                    theme: theme,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.showTooltip)
                  ValueListenableBuilder<int?>(
                    valueListenable: _activeIndex,
                    builder: (context, activeIdx, _) {
                      final tooltipData = buildTooltip(activeIdx);
                      if (tooltipData == null) return const SizedBox.shrink();
                      return FloatingChartTooltip(
                        data: tooltipData,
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
          onToggle: _toggleSeries,
        ),
      ],
    );
  }
}

class _LineSeriesGeometry {
  const _LineSeriesGeometry({
    required this.series,
    required this.color,
    required this.points,
    required this.path,
  });

  final ChartSeries series;
  final Color color;
  final List<Offset> points;
  final Path path;
}

class _LineGeometryCache {
  const _LineGeometryCache({
    required this.yTicks,
    required this.yScale,
    required this.series,
  });

  final List<double> yTicks;
  final LinearScale yScale;
  final List<_LineSeriesGeometry> series;
}

_LineGeometryCache _buildLineGeometry({
  required List<ChartSeries> allSeries,
  required List<ChartSeries> visibleSeries,
  required ChartCurve curve,
  required bool includeZero,
  required int tickCount,
  required List<ReferenceLine> referenceLines,
  required Rect plotRect,
  required ChartThemeData theme,
  required int count,
}) {
  final bounds = computeSeriesBounds(
    visibleSeries,
    includeZero: includeZero,
    referenceLines: referenceLines,
  );
  final nice = computeNiceTicks(
    bounds.min,
    bounds.max,
    targetCount: tickCount,
    includeZero: includeZero,
  );
  final yScale = LinearScale(
    domainMin: nice.min,
    domainMax: nice.max,
    rangeMin: plotRect.bottom,
    rangeMax: plotRect.top,
  );

  double xOf(int index) {
    if (count <= 1) return plotRect.center.dx;
    return plotRect.left + (index / (count - 1)) * plotRect.width;
  }

  final items = <_LineSeriesGeometry>[];
  for (final s in visibleSeries) {
    if (s.values.isEmpty) continue;
    final origIndex = allSeries.indexOf(s);
    final color = theme.resolveColor(origIndex, override: s.color);
    final points = <Offset>[
      for (var i = 0; i < s.values.length; i++)
        Offset(xOf(i), yScale.scale(s.values[i])),
    ];
    items.add(
      _LineSeriesGeometry(
        series: s,
        color: color,
        points: points,
        path: buildCurvePath(points, curve),
      ),
    );
  }

  return _LineGeometryCache(
    yTicks: nice.ticks,
    yScale: yScale,
    series: items,
  );
}

class _LineBasePainter extends CustomPainter {
  const _LineBasePainter({
    required this.geometry,
    required this.labels,
    required this.xAxis,
    required this.yAxis,
    required this.referenceLines,
    required this.plotRect,
    required this.pointCount,
    required this.progress,
    required this.theme,
  });

  final _LineGeometryCache geometry;
  final List<String> labels;
  final ChartAxisConfig xAxis;
  final ChartAxisConfig yAxis;
  final List<ReferenceLine> referenceLines;
  final Rect plotRect;
  final int pointCount;
  final double progress;
  final ChartThemeData theme;

  double _xOf(int index) {
    if (pointCount <= 1) return plotRect.center.dx;
    return plotRect.left + (index / (pointCount - 1)) * plotRect.width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (theme.backgroundColor != Colors.transparent) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = theme.backgroundColor,
      );
    }

    paintCartesianAxes(
      canvas: canvas,
      plotRect: plotRect,
      yTicks: geometry.yTicks,
      yScale: geometry.yScale,
      yAxis: yAxis,
      xAxis: xAxis,
      labels: labels,
      xPositionOf: _xOf,
      theme: theme,
      referenceLines: referenceLines,
    );

    if (geometry.series.isEmpty || pointCount == 0) return;

    final needsClip = progress < 0.999;
    if (needsClip) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          plotRect.left - 8,
          plotRect.top - 24,
          plotRect.left + plotRect.width * progress + 8,
          plotRect.bottom + 24,
        ),
      );
    }

    for (final item in geometry.series) {
      final s = item.series;
      final points = item.points;
      if (points.length >= 2) {
        if (s.glow) {
          drawSoftGlowPath(
            canvas,
            item.path,
            item.color,
            s.strokeWidth,
            sigma: s.glowBlurSigma,
          );
        }

        final strokePaint = Paint()
          ..color = item.color
          ..strokeWidth = s.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke;

        if (s.dashed) {
          drawDashedPath(
            canvas,
            item.path,
            strokePaint,
            dashLength: 7,
            gapLength: 5,
          );
        } else {
          canvas.drawPath(item.path, strokePaint);
        }
      }

      if (s.showDots || points.length == 1) {
        final dotPaint = Paint()..color = item.color;
        final ringPaint = Paint()
          ..color = theme.tooltipBackground
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        for (var i = 0; i < points.length; i++) {
          canvas.drawCircle(points[i], s.dotRadius, dotPaint);
          canvas.drawCircle(points[i], s.dotRadius, ringPaint);
        }
      }
    }

    if (needsClip) {
      canvas.restore();
    }

    if (referenceLines.isNotEmpty) {
      paintReferenceLineBadges(
        canvas: canvas,
        plotRect: plotRect,
        yScale: geometry.yScale,
        theme: theme,
        referenceLines: referenceLines,
      );
    }
  }

  @override
  bool shouldRepaint(_LineBasePainter old) {
    return old.progress != progress ||
        !identical(old.geometry, geometry) ||
        old.theme != theme ||
        !listEquals(old.labels, labels) ||
        !listEquals(old.referenceLines, referenceLines);
  }
}

class _LineOverlayPainter extends CustomPainter {
  const _LineOverlayPainter({
    required this.geometry,
    required this.plotRect,
    required this.pointCount,
    required this.activeIndex,
    required this.theme,
  });

  final _LineGeometryCache geometry;
  final Rect plotRect;
  final int pointCount;
  final int? activeIndex;
  final ChartThemeData theme;

  double _xOf(int index) {
    if (pointCount <= 1) return plotRect.center.dx;
    return plotRect.left + (index / (pointCount - 1)) * plotRect.width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final idx = activeIndex;
    if (idx == null || idx >= pointCount || geometry.series.isEmpty) return;

    paintVerticalCrosshair(
      canvas: canvas,
      plotRect: plotRect,
      x: _xOf(idx),
      theme: theme,
    );

    final ringPaint = Paint()
      ..color = theme.tooltipBackground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (final item in geometry.series) {
      if (idx >= item.points.length) continue;
      final pt = item.points[idx];
      final r = item.series.dotRadius;
      canvas
        ..drawCircle(
            pt, r + 5.5, Paint()..color = applyOpacity(item.color, 0.22))
        ..drawCircle(pt, r + 1.5, Paint()..color = item.color)
        ..drawCircle(pt, r + 1.5, ringPaint);
    }
  }

  @override
  bool shouldRepaint(_LineOverlayPainter old) {
    return old.activeIndex != activeIndex ||
        !identical(old.geometry, geometry) ||
        old.theme != theme;
  }
}
