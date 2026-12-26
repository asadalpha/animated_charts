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

/// Animated gradient area chart supporting single, multi-series, and stacked
/// modes with smooth touch scrubbing.
class AreaChart extends StatefulWidget {
  /// Creates an area chart.
  const AreaChart({
    required this.series,
    this.labels = const [],
    this.curve = ChartCurve.smooth,
    this.stacked = false,
    this.xAxis = const ChartAxisConfig(showGrid: false),
    this.yAxis = const ChartAxisConfig(),
    this.referenceLines = const [],
    this.insets = const ChartInsets(top: 16, right: 16, bottom: 28, left: 46),
    this.includeZero = true,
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

  /// Convenience constructor for plotting a single gradient area series.
  factory AreaChart.single({
    required List<double> values,
    String label = 'Value',
    List<String> labels = const [],
    Color? color,
    double strokeWidth = 2.5,
    double fillOpacity = 0.24,
    bool glow = false,
    ChartCurve curve = ChartCurve.smooth,
    ChartAxisConfig xAxis = const ChartAxisConfig(showGrid: false),
    ChartAxisConfig yAxis = const ChartAxisConfig(),
    List<ReferenceLine> referenceLines = const [],
    ChartInsets insets =
        const ChartInsets(top: 16, right: 16, bottom: 28, left: 46),
    bool includeZero = true,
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
    return AreaChart(
      series: [
        ChartSeries(
          id: 'default',
          label: label,
          values: values,
          color: color,
          strokeWidth: strokeWidth,
          fillOpacity: fillOpacity,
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

  /// Stacks series cumulatively from zero when `true`.
  final bool stacked;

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
  State<AreaChart> createState() => _AreaChartState();
}

class _AreaChartState extends State<AreaChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final ChartHapticController _haptics = ChartHapticController();
  final Set<String> _hiddenIds = <String>{};
  final ValueNotifier<int?> _activeIndex = ValueNotifier<int?>(null);
  bool _hasStarted = false;

  Object? _cacheKey;
  _AreaGeometryCache? _geometry;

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
  void didUpdateWidget(AreaChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.series, widget.series) ||
        oldWidget.stacked != widget.stacked ||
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
      label: widget.semanticLabel ?? 'Area chart with ${visible.length} series',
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
            widget.stacked,
            widget.includeZero,
            widget.yAxis.tickCount,
            Object.hashAll(widget.referenceLines),
            plotRect,
            theme.seriesColors.hashCode,
          );
          final geom = (_cacheKey == key && _geometry != null)
              ? _geometry!
              : () {
                  final built = _buildAreaGeometry(
                    allSeries: widget.series,
                    visibleSeries: visible,
                    curve: widget.curve,
                    stacked: widget.stacked,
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
            for (final item in geom.bands) {
              if (idx >= item.upperPoints.length) continue;
              final v = idx < item.series.values.length
                  ? item.series.values[idx]
                  : 0.0;
              minY = math.min(minY, item.upperPoints[idx].dy);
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
                              painter: _AreaBasePainter(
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
                                  painter: _AreaOverlayPainter(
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

class _AreaBandGeometry {
  const _AreaBandGeometry({
    required this.series,
    required this.color,
    required this.upperPoints,
    required this.areaPath,
    required this.strokePath,
    required this.shader,
  });

  final ChartSeries series;
  final Color color;
  final List<Offset> upperPoints;
  final Path? areaPath;
  final Path? strokePath;
  final Shader shader;
}

class _AreaGeometryCache {
  const _AreaGeometryCache({
    required this.yTicks,
    required this.yScale,
    required this.bands,
  });

  final List<double> yTicks;
  final LinearScale yScale;
  final List<_AreaBandGeometry> bands;
}

_AreaGeometryCache _buildAreaGeometry({
  required List<ChartSeries> allSeries,
  required List<ChartSeries> visibleSeries,
  required ChartCurve curve,
  required bool stacked,
  required bool includeZero,
  required int tickCount,
  required List<ReferenceLine> referenceLines,
  required Rect plotRect,
  required ChartThemeData theme,
  required int count,
}) {
  final bounds = computeSeriesBounds(
    visibleSeries,
    stacked: stacked,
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
  final zeroY = yScale.scale(0).clamp(plotRect.top, plotRect.bottom);
  final cumulative = List<double>.filled(count, 0.0);
  final previousUpperPoints = <Offset>[];
  final bands = <_AreaBandGeometry>[];

  double xOf(int index) {
    if (count <= 1) return plotRect.center.dx;
    return plotRect.left + (index / (count - 1)) * plotRect.width;
  }

  for (final s in visibleSeries) {
    final origIndex = allSeries.indexOf(s);
    final color = theme.resolveColor(origIndex, override: s.color);
    final upperPoints = <Offset>[];
    final lowerPoints = <Offset>[];

    for (var i = 0; i < count; i++) {
      final v = i < s.values.length ? s.values[i] : 0.0;
      final x = xOf(i);
      if (stacked) {
        lowerPoints.add(
          previousUpperPoints.length == count
              ? previousUpperPoints[i]
              : Offset(x, zeroY),
        );
        cumulative[i] += v;
        upperPoints.add(Offset(x, yScale.scale(cumulative[i])));
      } else {
        upperPoints.add(Offset(x, yScale.scale(v)));
      }
    }

    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        applyOpacity(color, s.fillOpacity),
        applyOpacity(color, stacked ? s.fillOpacity * 0.32 : 0.02),
      ],
    ).createShader(plotRect);

    Path? areaPath;
    Path? strokePath;
    if (upperPoints.length >= 2) {
      areaPath = stacked && previousUpperPoints.length == count
          ? buildClosedAreaBetweenPaths(upperPoints, lowerPoints, curve)
          : buildClosedAreaPath(upperPoints, curve, zeroY);
      strokePath = buildCurvePath(upperPoints, curve);
    }

    bands.add(
      _AreaBandGeometry(
        series: s,
        color: color,
        upperPoints: upperPoints,
        areaPath: areaPath,
        strokePath: strokePath,
        shader: shader,
      ),
    );

    if (stacked) {
      previousUpperPoints
        ..clear()
        ..addAll(upperPoints);
    }
  }

  return _AreaGeometryCache(
    yTicks: nice.ticks,
    yScale: yScale,
    bands: bands,
  );
}

class _AreaBasePainter extends CustomPainter {
  const _AreaBasePainter({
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

  final _AreaGeometryCache geometry;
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

    if (geometry.bands.isEmpty || pointCount == 0) return;

    final needsClip = progress < 0.999;
    if (needsClip) {
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          plotRect.left - 8,
          plotRect.top - 16,
          plotRect.left + plotRect.width * progress + 8,
          plotRect.bottom + 16,
        ),
      );
    }

    for (final band in geometry.bands) {
      if (band.areaPath == null || band.strokePath == null) continue;
      canvas.drawPath(band.areaPath!, Paint()..shader = band.shader);

      if (band.series.glow) {
        drawSoftGlowPath(
          canvas,
          band.strokePath!,
          band.color,
          band.series.strokeWidth,
          sigma: band.series.glowBlurSigma,
        );
      }
      canvas.drawPath(
        band.strokePath!,
        Paint()
          ..color = band.color
          ..strokeWidth = band.series.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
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
  bool shouldRepaint(_AreaBasePainter old) {
    return old.progress != progress ||
        !identical(old.geometry, geometry) ||
        old.theme != theme ||
        !listEquals(old.labels, labels) ||
        !listEquals(old.referenceLines, referenceLines);
  }
}

class _AreaOverlayPainter extends CustomPainter {
  const _AreaOverlayPainter({
    required this.geometry,
    required this.plotRect,
    required this.pointCount,
    required this.activeIndex,
    required this.theme,
  });

  final _AreaGeometryCache geometry;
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
    if (idx == null || idx >= pointCount || geometry.bands.isEmpty) return;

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

    for (final band in geometry.bands) {
      if (idx >= band.upperPoints.length) continue;
      final pt = band.upperPoints[idx];
      canvas
        ..drawCircle(pt, 8.5, Paint()..color = applyOpacity(band.color, 0.22))
        ..drawCircle(pt, 4.5, Paint()..color = band.color)
        ..drawCircle(pt, 4.5, ringPaint);
    }
  }

  @override
  bool shouldRepaint(_AreaOverlayPainter old) {
    return old.activeIndex != activeIndex ||
        !identical(old.geometry, geometry) ||
        old.theme != theme;
  }
}
