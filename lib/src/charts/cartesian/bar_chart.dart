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
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_legend.dart';
import '../../interaction/chart_scrubber.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';
import 'cartesian_axes.dart';

/// Stacking/grouping layout for [BarChart].
enum BarChartMode {
  /// Side-by-side bars for each series within a category group.
  grouped,

  /// Bars stacked cumulatively from the zero baseline.
  stacked,
}

/// Animated vertical or horizontal bar/column chart supporting grouped and
/// stacked layouts, rounded corners, threshold lines, and touch scrubbing.
class BarChart extends StatefulWidget {
  /// Creates a bar chart.
  const BarChart({
    required this.series,
    this.labels = const [],
    this.mode = BarChartMode.grouped,
    this.orientation = Axis.vertical,
    this.barRadius = 6.0,
    this.groupPadding = 0.28,
    this.barGap = 3.0,
    this.showValues = false,
    this.xAxis = const ChartAxisConfig(showGrid: false),
    this.yAxis = const ChartAxisConfig(),
    this.referenceLines = const [],
    this.insets = const ChartInsets(top: 18, right: 16, bottom: 28, left: 46),
    this.interactive = true,
    this.showLegend = false,
    this.showTooltip = true,
    this.tooltipBuilder,
    this.valueFormatter,
    this.onActiveIndexChanged,
    this.animation = const ChartAnimationConfig(staggerFraction: 0.28),
    this.semanticLabel,
    super.key,
  });

  /// Convenience constructor for plotting a single series of bars/columns.
  factory BarChart.single({
    required List<double> values,
    String label = 'Value',
    List<String> labels = const [],
    Color? color,
    Axis orientation = Axis.vertical,
    double barRadius = 6.0,
    double groupPadding = 0.28,
    bool showValues = false,
    ChartAxisConfig xAxis = const ChartAxisConfig(showGrid: false),
    ChartAxisConfig yAxis = const ChartAxisConfig(),
    List<ReferenceLine> referenceLines = const [],
    ChartInsets insets =
        const ChartInsets(top: 18, right: 16, bottom: 28, left: 46),
    bool interactive = true,
    bool showLegend = false,
    bool showTooltip = true,
    ChartTooltipBuilder? tooltipBuilder,
    ChartValueFormatter? valueFormatter,
    ValueChanged<int?>? onActiveIndexChanged,
    ChartAnimationConfig animation =
        const ChartAnimationConfig(staggerFraction: 0.28),
    String? semanticLabel,
    Key? key,
  }) {
    return BarChart(
      series: [
        ChartSeries(
          id: 'default',
          label: label,
          values: values,
          color: color,
        ),
      ],
      labels: labels,
      orientation: orientation,
      barRadius: barRadius,
      groupPadding: groupPadding,
      showValues: showValues,
      xAxis: xAxis,
      yAxis: yAxis,
      referenceLines: referenceLines,
      insets: insets,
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

  /// Series plotted as bars.
  final List<ChartSeries> series;

  /// Category labels aligned with each index.
  final List<String> labels;

  /// Grouped or stacked layout.
  final BarChartMode mode;

  /// Vertical columns (`Axis.vertical`) or horizontal bars (`Axis.horizontal`).
  final Axis orientation;

  /// Corner radius on the outer cap of each bar.
  final double barRadius;

  /// Inner padding fraction between category groups (`0.0..0.8`).
  final double groupPadding;

  /// Pixel gap between grouped sibling bars.
  final double barGap;

  /// Draws formatted numeric value labels beside each bar cap.
  final bool showValues;

  /// Category axis configuration (shown at bottom for vertical charts).
  final ChartAxisConfig xAxis;

  /// Value axis configuration (shown on left for vertical charts).
  final ChartAxisConfig yAxis;

  /// Optional threshold reference lines.
  final List<ReferenceLine> referenceLines;

  /// Reserved padding around the plot area.
  final ChartInsets insets;

  /// Enables tap, drag scrubbing, and hover highlights.
  final bool interactive;

  /// Shows an interactive legend allowing series toggling.
  final bool showLegend;

  /// Shows the floating tooltip while scrubbing.
  final bool showTooltip;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Optional value formatter for tooltips and inline value labels.
  final ChartValueFormatter? valueFormatter;

  /// Callback fired when the active category index changes.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<BarChart>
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
  void didUpdateWidget(BarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.series, widget.series) ||
        oldWidget.mode != widget.mode ||
        oldWidget.orientation != widget.orientation) {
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
    final isVertical = widget.orientation == Axis.vertical;
    final isStacked = widget.mode == BarChartMode.stacked;

    final effectiveInsets = isVertical
        ? ChartInsets(
            top: widget.insets.top,
            right: widget.insets.right,
            bottom: widget.xAxis.showLabels ? widget.insets.bottom : 8,
            left: widget.yAxis.showLabels ? widget.insets.left : 12,
          )
        : ChartInsets(
            top: 12,
            right: widget.showValues ? 40 : 18,
            bottom: widget.yAxis.showLabels ? 26 : 8,
            left: widget.xAxis.showLabels ? 64 : 12,
          );

    final chartArea = Semantics(
      label: widget.semanticLabel ?? 'Bar chart with ${visible.length} series',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220,
          );
          final plotRect = effectiveInsets.deflateSize(size);
          final bounds = computeSeriesBounds(
            visible,
            stacked: isStacked,
            includeZero: true,
            referenceLines: widget.referenceLines,
          );
          final nice = computeNiceTicks(
            bounds.min,
            bounds.max,
            targetCount: widget.yAxis.tickCount,
            includeZero: true,
          );

          final valueScale = LinearScale(
            domainMin: nice.min,
            domainMax: nice.max,
            rangeMin: isVertical ? plotRect.bottom : plotRect.left,
            rangeMax: isVertical ? plotRect.top : plotRect.right,
          );

          final bandScale = BandScale(
            count: count,
            rangeMin: isVertical ? plotRect.left : plotRect.top,
            rangeMax: isVertical ? plotRect.right : plotRect.bottom,
            paddingInner: widget.groupPadding,
            paddingOuter: widget.groupPadding * 0.5,
          );

          void updateScrub(Offset localPos) {
            if (count == 0) return;
            final coord = isVertical ? localPos.dx : localPos.dy;
            final idx = bandScale.nearestIndex(coord);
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
            var maxVal = 0.0;
            var sumPos = 0.0;
            for (final s in visible) {
              if (idx >= s.values.length) continue;
              final origIndex = widget.series.indexOf(s);
              final v = s.values[idx];
              if (isStacked && v >= 0) sumPos += v;
              maxVal = math.max(maxVal, v);
              entries.add(
                ChartTooltipEntry(
                  label: s.label,
                  valueText: formatter(v),
                  color: theme.resolveColor(origIndex, override: s.color),
                ),
              );
            }
            if (entries.isEmpty) return null;
            final title =
                idx < widget.labels.length ? widget.labels[idx] : '#${idx + 1}';
            final targetVal = isStacked ? sumPos : maxVal;
            final anchor = isVertical
                ? Offset(bandScale.centerOf(idx), valueScale.scale(targetVal))
                : Offset(valueScale.scale(targetVal), bandScale.centerOf(idx));
            return ChartTooltipData(
              index: idx,
              title: title,
              entries: entries,
              anchor: anchor,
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
                  axis: isVertical ? Axis.horizontal : Axis.vertical,
                  onPositionChanged: updateScrub,
                  onScrubEnd: endScrub,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_controller, _activeIndex]),
                      builder: (context, _) {
                        final progress = animCurve.transform(_controller.value);
                        return CustomPaint(
                          size: size,
                          painter: _BarChartPainter(
                            allSeries: widget.series,
                            visibleSeries: visible,
                            labels: widget.labels,
                            mode: widget.mode,
                            orientation: widget.orientation,
                            barRadius: widget.barRadius,
                            barGap: widget.barGap,
                            showValues: widget.showValues,
                            valueFormatter: widget.valueFormatter ??
                                widget.yAxis.labelFormatter ??
                                defaultChartValueFormatter,
                            xAxis: widget.xAxis,
                            yAxis: widget.yAxis,
                            referenceLines: widget.referenceLines,
                            plotRect: plotRect,
                            valueTicks: nice.ticks,
                            valueScale: valueScale,
                            bandScale: bandScale,
                            groupCount: count,
                            progress: progress,
                            staggerFraction: widget.animation.staggerFraction,
                            activeIndex: _activeIndex.value,
                            theme: theme,
                          ),
                        );
                      },
                    ),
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

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.allSeries,
    required this.visibleSeries,
    required this.labels,
    required this.mode,
    required this.orientation,
    required this.barRadius,
    required this.barGap,
    required this.showValues,
    required this.valueFormatter,
    required this.xAxis,
    required this.yAxis,
    required this.referenceLines,
    required this.plotRect,
    required this.valueTicks,
    required this.valueScale,
    required this.bandScale,
    required this.groupCount,
    required this.progress,
    required this.staggerFraction,
    required this.activeIndex,
    required this.theme,
  });

  final List<ChartSeries> allSeries;
  final List<ChartSeries> visibleSeries;
  final List<String> labels;
  final BarChartMode mode;
  final Axis orientation;
  final double barRadius;
  final double barGap;
  final bool showValues;
  final ChartValueFormatter valueFormatter;
  final ChartAxisConfig xAxis;
  final ChartAxisConfig yAxis;
  final List<ReferenceLine> referenceLines;
  final Rect plotRect;
  final List<double> valueTicks;
  final LinearScale valueScale;
  final BandScale bandScale;
  final int groupCount;
  final double progress;
  final double staggerFraction;
  final int? activeIndex;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    if (theme.backgroundColor != Colors.transparent) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = theme.backgroundColor,
      );
    }

    final isVertical = orientation == Axis.vertical;
    final isStacked = mode == BarChartMode.stacked;

    if (isVertical) {
      paintCartesianAxes(
        canvas: canvas,
        plotRect: plotRect,
        yTicks: valueTicks,
        yScale: valueScale,
        yAxis: yAxis,
        xAxis: xAxis,
        labels: labels,
        xPositionOf: bandScale.centerOf,
        theme: theme,
        referenceLines: referenceLines,
      );
    } else {
      _paintHorizontalAxes(canvas);
    }

    if (visibleSeries.isEmpty || groupCount == 0) return;

    // Subtle column highlight band behind active group.
    if (activeIndex != null && activeIndex! < groupCount) {
      final start = bandScale.startOf(activeIndex!) - 4;
      final end = start + bandScale.bandwidth + 8;
      final highlightRect = isVertical
          ? Rect.fromLTRB(start, plotRect.top, end, plotRect.bottom)
          : Rect.fromLTRB(plotRect.left, start, plotRect.right, end);
      canvas.drawRRect(
        RRect.fromRectAndRadius(highlightRect, const Radius.circular(6)),
        Paint()..color = applyOpacity(theme.crosshairColor, 0.08),
      );
    }

    final seriesCount = visibleSeries.length;
    final totalGap = barGap * math.max(0, seriesCount - 1);
    final singleBarSize = isStacked
        ? bandScale.bandwidth
        : math.max(2.0, (bandScale.bandwidth - totalGap) / seriesCount);

    for (var i = 0; i < groupCount; i++) {
      final itemProgress = staggeredProgress(
        progress: progress,
        index: i,
        count: groupCount,
        staggerFraction: staggerFraction,
      );

      final groupStart = bandScale.startOf(i);
      var posBase = 0.0;
      var negBase = 0.0;

      for (var sIdx = 0; sIdx < seriesCount; sIdx++) {
        final s = visibleSeries[sIdx];
        if (i >= s.values.length) continue;
        final rawValue = s.values[i];
        if (!rawValue.isFinite) continue;

        final origIndex = allSeries.indexOf(s);
        final baseColor = theme.resolveColor(origIndex, override: s.color);
        final isDimmed = activeIndex != null && activeIndex != i;
        final color = isDimmed ? applyOpacity(baseColor, 0.45) : baseColor;

        double fromVal;
        double toVal;
        if (isStacked) {
          if (rawValue >= 0) {
            fromVal = posBase;
            toVal = posBase + rawValue * itemProgress;
            posBase += rawValue;
          } else {
            fromVal = negBase;
            toVal = negBase + rawValue * itemProgress;
            negBase += rawValue;
          }
        } else {
          fromVal = 0;
          toVal = rawValue * itemProgress;
        }

        final p0 = valueScale.scale(fromVal);
        final p1 = valueScale.scale(toVal);
        final crossStart = isStacked
            ? groupStart
            : groupStart + sIdx * (singleBarSize + barGap);
        final crossEnd = crossStart + singleBarSize;

        final rect = isVertical
            ? Rect.fromLTRB(
                crossStart,
                math.min(p0, p1),
                crossEnd,
                math.max(p0, p1),
              )
            : Rect.fromLTRB(
                math.min(p0, p1),
                crossStart,
                math.max(p0, p1),
                crossEnd,
              );

        if (rect.width <= 0 || rect.height <= 0) continue;

        final isTopSegment = !isStacked ||
            sIdx == seriesCount - 1 ||
            (sIdx < seriesCount - 1 &&
                i < visibleSeries[sIdx + 1].values.length &&
                visibleSeries[sIdx + 1].values[i] == 0);

        final radius = Radius.circular(
          isTopSegment
              ? math.min(barRadius, math.min(rect.width, rect.height) * 0.5)
              : 0,
        );
        final rrect = isVertical
            ? (rawValue >= 0
                ? RRect.fromRectAndCorners(
                    rect,
                    topLeft: radius,
                    topRight: radius,
                  )
                : RRect.fromRectAndCorners(
                    rect,
                    bottomLeft: radius,
                    bottomRight: radius,
                  ))
            : (rawValue >= 0
                ? RRect.fromRectAndCorners(
                    rect,
                    topRight: radius,
                    bottomRight: radius,
                  )
                : RRect.fromRectAndCorners(
                    rect,
                    topLeft: radius,
                    bottomLeft: radius,
                  ));

        canvas.drawRRect(rrect, Paint()..color = color);

        if (showValues && itemProgress > 0.7 && (!isStacked || isTopSegment)) {
          final text = valueFormatter(
            isStacked ? (rawValue >= 0 ? posBase : negBase) : rawValue,
          );
          final painter = sharedChartTextCache.obtain(
            text,
            theme.valueTextStyle,
          );
          final offset = isVertical
              ? Offset(
                  rect.center.dx - painter.width * 0.5,
                  rawValue >= 0
                      ? rect.top - painter.height - 4
                      : rect.bottom + 4,
                )
              : Offset(
                  rawValue >= 0
                      ? rect.right + 6
                      : rect.left - painter.width - 6,
                  rect.center.dy - painter.height * 0.5,
                );
          painter.paint(canvas, offset);
        }
      }
    }

    if (isVertical && referenceLines.isNotEmpty) {
      paintReferenceLineBadges(
        canvas: canvas,
        plotRect: plotRect,
        yScale: valueScale,
        theme: theme,
        referenceLines: referenceLines,
      );
    }
  }

  void _paintHorizontalAxes(Canvas canvas) {
    final gridPaint = Paint()
      ..color = theme.gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final tick in valueTicks) {
      final x = valueScale.scale(tick);
      if (yAxis.showGrid) {
        final start = Offset(x, plotRect.top);
        final end = Offset(x, plotRect.bottom);
        if (yAxis.gridDashed) {
          drawDashedLine(canvas, start, end, gridPaint);
        } else {
          canvas.drawLine(start, end, gridPaint);
        }
      }
      if (yAxis.showLabels) {
        final painter = sharedChartTextCache.obtain(
          valueFormatter(tick),
          theme.labelTextStyle,
        );
        painter.paint(
          canvas,
          Offset(x - painter.width * 0.5, plotRect.bottom + 6),
        );
      }
    }

    if (xAxis.showLabels) {
      final maxLabelW = math.max<double>(20, plotRect.left - 10);
      for (var i = 0; i < labels.length && i < groupCount; i++) {
        final y = bandScale.centerOf(i);
        final painter = sharedChartTextCache.obtain(
          labels[i],
          theme.labelTextStyle,
          maxWidth: maxLabelW,
        );
        painter.paint(
          canvas,
          Offset(plotRect.left - painter.width - 8, y - painter.height * 0.5),
        );
      }
    }

    // Reference lines drawn vertically for horizontal bars.
    for (final ref in referenceLines) {
      final x = valueScale.scale(ref.value);
      if (x < plotRect.left - 1 || x > plotRect.right + 1) continue;
      final refColor = ref.color ?? theme.crosshairColor;
      final refPaint = Paint()
        ..color = applyOpacity(refColor, 0.85)
        ..strokeWidth = ref.strokeWidth
        ..style = PaintingStyle.stroke;
      final start = Offset(x, plotRect.top);
      final end = Offset(x, plotRect.bottom);
      if (ref.dashed) {
        drawDashedLine(canvas, start, end, refPaint,
            dashLength: 5, gapLength: 4);
      } else {
        canvas.drawLine(start, end, refPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.mode != mode ||
        old.orientation != orientation ||
        old.barRadius != barRadius ||
        old.showValues != showValues ||
        old.plotRect != plotRect ||
        old.theme != theme ||
        !listEquals(old.visibleSeries, visibleSeries) ||
        !listEquals(old.labels, labels) ||
        !listEquals(old.referenceLines, referenceLines);
  }
}
