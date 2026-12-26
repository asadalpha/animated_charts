import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/chart_data.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_legend.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// Builder for a widget centered inside a donut [PieChart].
typedef PieCenterBuilder = Widget Function(
  BuildContext context,
  int? activeIndex,
  PieSlice? activeSlice,
  double totalValue,
);

/// Animated Pie, Donut, and partial-sweep (semicircle) chart with tap-to-focus
/// slice explosion, rounded pad gaps, center KPI slot, and tooltips.
class PieChart extends StatefulWidget {
  /// Creates a pie or donut chart.
  const PieChart({
    required this.slices,
    this.innerRadiusRatio = 0.0,
    this.padAngle = 0.025,
    this.startAngle = -math.pi / 2,
    this.sweepAngle = math.pi * 2,
    this.explodeDistance = 8.0,
    this.showBadges = false,
    this.showLegend = false,
    this.showTooltip = true,
    this.interactive = true,
    this.centerBuilder,
    this.tooltipBuilder,
    this.valueFormatter,
    this.onActiveIndexChanged,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Convenience constructor creating a donut chart with a hollow center.
  factory PieChart.donut({
    required List<PieSlice> slices,
    double innerRadiusRatio = 0.62,
    double padAngle = 0.03,
    double explodeDistance = 8.0,
    bool showBadges = false,
    bool showLegend = false,
    bool showTooltip = true,
    bool interactive = true,
    PieCenterBuilder? centerBuilder,
    ChartTooltipBuilder? tooltipBuilder,
    ChartValueFormatter? valueFormatter,
    ValueChanged<int?>? onActiveIndexChanged,
    ChartAnimationConfig animation = const ChartAnimationConfig(),
    String? semanticLabel,
    Key? key,
  }) {
    return PieChart(
      slices: slices,
      innerRadiusRatio: innerRadiusRatio,
      padAngle: padAngle,
      explodeDistance: explodeDistance,
      showBadges: showBadges,
      showLegend: showLegend,
      showTooltip: showTooltip,
      interactive: interactive,
      centerBuilder: centerBuilder,
      tooltipBuilder: tooltipBuilder,
      valueFormatter: valueFormatter,
      onActiveIndexChanged: onActiveIndexChanged,
      animation: animation,
      semanticLabel: semanticLabel,
      key: key,
    );
  }

  /// Convenience constructor creating a semicircle (180°) gauge-style donut.
  factory PieChart.semicircle({
    required List<PieSlice> slices,
    double innerRadiusRatio = 0.62,
    double padAngle = 0.03,
    double explodeDistance = 8.0,
    bool showBadges = false,
    bool showLegend = false,
    bool showTooltip = true,
    bool interactive = true,
    PieCenterBuilder? centerBuilder,
    ChartTooltipBuilder? tooltipBuilder,
    ChartValueFormatter? valueFormatter,
    ValueChanged<int?>? onActiveIndexChanged,
    ChartAnimationConfig animation = const ChartAnimationConfig(),
    String? semanticLabel,
    Key? key,
  }) {
    return PieChart(
      slices: slices,
      innerRadiusRatio: innerRadiusRatio,
      padAngle: padAngle,
      startAngle: -math.pi,
      sweepAngle: math.pi,
      explodeDistance: explodeDistance,
      showBadges: showBadges,
      showLegend: showLegend,
      showTooltip: showTooltip,
      interactive: interactive,
      centerBuilder: centerBuilder,
      tooltipBuilder: tooltipBuilder,
      valueFormatter: valueFormatter,
      onActiveIndexChanged: onActiveIndexChanged,
      animation: animation,
      semanticLabel: semanticLabel,
      key: key,
    );
  }

  /// Slices rendered in clockwise order.
  final List<PieSlice> slices;

  /// Ratio of inner hole radius to outer radius (`0.0` = full pie, `0.62` = donut).
  final double innerRadiusRatio;

  /// Angular gap (radians) between adjacent slices.
  final double padAngle;

  /// Starting angle in radians (`-math.pi / 2` = 12 o'clock).
  final double startAngle;

  /// Total angular sweep in radians (`math.pi * 2` = full circle, `math.pi` = semicircle).
  final double sweepAngle;

  /// Outward radial offset applied to the active/selected slice.
  final double explodeDistance;

  /// Draws percentage or custom [PieSlice.badge] labels on slices.
  final bool showBadges;

  /// Shows an interactive legend below the chart.
  final bool showLegend;

  /// Shows a floating tooltip near the selected slice.
  final bool showTooltip;

  /// Enables tap/hover slice selection.
  final bool interactive;

  /// Optional widget rendered inside the donut hole.
  final PieCenterBuilder? centerBuilder;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Optional numeric formatter for tooltips.
  final ChartValueFormatter? valueFormatter;

  /// Callback fired when the active slice index changes.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<PieChart> createState() => _PieChartState();
}

class _PieChartState extends State<PieChart>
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
      duration: widget.animation.duration ?? const Duration(milliseconds: 700),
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
  void didUpdateWidget(PieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.slices, widget.slices) ||
        oldWidget.innerRadiusRatio != widget.innerRadiusRatio ||
        oldWidget.sweepAngle != widget.sweepAngle) {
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

  List<PieSlice> get _visibleSlices => widget.slices
      .where((s) => !_hiddenIds.contains(s.id) && s.value > 0)
      .toList();

  void _toggleSlice(String id) {
    setState(() {
      if (_hiddenIds.contains(id)) {
        _hiddenIds.remove(id);
      } else if (_hiddenIds.length < widget.slices.length - 1) {
        _hiddenIds.add(id);
      }
      _activeIndex.value = null;
    });
    if (shouldAnimateChart(context, widget.animation)) {
      _controller.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final visible = _visibleSlices;
    final total = visible.fold<double>(0.0, (sum, s) => sum + s.value);

    final chartArea = Semantics(
      label: widget.semanticLabel ?? 'Pie chart with ${visible.length} slices',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 240,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 240,
          );
          final isSemi = widget.sweepAngle <= math.pi + 0.05;
          final outerRadius = math.max(
            12.0,
            (isSemi
                    ? math.min(size.width * 0.5, size.height)
                    : math.min(size.width, size.height) * 0.5) -
                widget.explodeDistance -
                10,
          );
          final innerRadius =
              outerRadius * widget.innerRadiusRatio.clamp(0.0, 0.9);
          final center = isSemi
              ? Offset(size.width * 0.5, size.height * 0.84)
              : Offset(size.width * 0.5, size.height * 0.5);

          int? hitTestSlice(Offset pos) {
            if (visible.isEmpty || total <= 0) return null;
            final dx = pos.dx - center.dx;
            final dy = pos.dy - center.dy;
            final dist = math.sqrt(dx * dx + dy * dy);
            if (dist > outerRadius + widget.explodeDistance + 8 ||
                dist < innerRadius - 8) {
              return null;
            }
            var angle = math.atan2(dy, dx) - widget.startAngle;
            while (angle < 0) {
              angle += math.pi * 2;
            }
            while (angle >= math.pi * 2) {
              angle -= math.pi * 2;
            }
            if (angle > widget.sweepAngle) return null;

            var cursor = 0.0;
            for (var i = 0; i < visible.length; i++) {
              final sliceSweep = (visible[i].value / total) * widget.sweepAngle;
              if (angle >= cursor && angle <= cursor + sliceSweep) {
                return i;
              }
              cursor += sliceSweep;
            }
            return null;
          }

          void selectAt(Offset pos, {bool toggle = false}) {
            final hit = hitTestSlice(pos);
            final next = (toggle && hit == _activeIndex.value) ? null : hit;
            _haptics.notifyIndexChanged(next, enabled: theme.enableHaptics);
            if (next != _activeIndex.value) {
              _activeIndex.value = next;
              widget.onActiveIndexChanged?.call(next);
            }
          }

          ChartTooltipData? buildTooltip(int? idx) {
            if (idx == null || idx >= visible.length || total <= 0) return null;
            final slice = visible[idx];
            final origIndex = widget.slices.indexOf(slice);
            final formatter =
                widget.valueFormatter ?? defaultChartValueFormatter;
            final pct = (slice.value / total) * 100;

            var cursor = widget.startAngle;
            for (var i = 0; i < idx; i++) {
              cursor += (visible[i].value / total) * widget.sweepAngle;
            }
            final midAngle =
                cursor + ((slice.value / total) * widget.sweepAngle) * 0.5;
            final anchorRadius = (outerRadius + innerRadius) * 0.55;
            final anchor = Offset(
              center.dx + math.cos(midAngle) * anchorRadius,
              center.dy + math.sin(midAngle) * anchorRadius,
            );

            return ChartTooltipData(
              index: idx,
              title: slice.label,
              entries: [
                ChartTooltipEntry(
                  label: '${pct.toStringAsFixed(1)}%',
                  valueText: formatter(slice.value),
                  color: theme.resolveColor(origIndex, override: slice.color),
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
                      ? (e) => selectAt(e.localPosition)
                      : null,
                  onExit: widget.interactive
                      ? (_) {
                          _haptics.reset();
                          if (_activeIndex.value != null) {
                            _activeIndex.value = null;
                            widget.onActiveIndexChanged?.call(null);
                          }
                        }
                      : null,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: widget.interactive
                        ? (d) => selectAt(d.localPosition, toggle: true)
                        : null,
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation:
                            Listenable.merge([_controller, _activeIndex]),
                        builder: (context, _) {
                          final progress = animCurve.transform(
                            _controller.value,
                          );
                          return CustomPaint(
                            size: size,
                            painter: _PieChartPainter(
                              allSlices: widget.slices,
                              visibleSlices: visible,
                              total: total,
                              center: center,
                              outerRadius: outerRadius,
                              innerRadius: innerRadius,
                              padAngle: widget.padAngle,
                              startAngle: widget.startAngle,
                              sweepAngle: widget.sweepAngle,
                              explodeDistance: widget.explodeDistance,
                              showBadges: widget.showBadges,
                              activeIndex: _activeIndex.value,
                              progress: progress,
                              theme: theme,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                if (widget.centerBuilder != null && innerRadius > 16)
                  Positioned(
                    left: center.dx - innerRadius * 0.9,
                    top: isSemi
                        ? center.dy - innerRadius * 0.85
                        : center.dy - innerRadius * 0.9,
                    width: innerRadius * 1.8,
                    height: isSemi ? innerRadius * 0.9 : innerRadius * 1.8,
                    child: IgnorePointer(
                      child: Center(
                        child: ValueListenableBuilder<int?>(
                          valueListenable: _activeIndex,
                          builder: (context, activeIdx, _) {
                            final activeSlice = (activeIdx != null &&
                                    activeIdx < visible.length)
                                ? visible[activeIdx]
                                : null;
                            return widget.centerBuilder!(
                              context,
                              activeIdx,
                              activeSlice,
                              total,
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
          alignment: WrapAlignment.center,
          items: [
            for (var i = 0; i < widget.slices.length; i++)
              ChartLegendItem(
                id: widget.slices[i].id,
                label: widget.slices[i].label,
                color: theme.resolveColor(i, override: widget.slices[i].color),
                active: !_hiddenIds.contains(widget.slices[i].id),
              ),
          ],
          onToggle: _toggleSlice,
        ),
      ],
    );
  }
}

class _PieChartPainter extends CustomPainter {
  const _PieChartPainter({
    required this.allSlices,
    required this.visibleSlices,
    required this.total,
    required this.center,
    required this.outerRadius,
    required this.innerRadius,
    required this.padAngle,
    required this.startAngle,
    required this.sweepAngle,
    required this.explodeDistance,
    required this.showBadges,
    required this.activeIndex,
    required this.progress,
    required this.theme,
  });

  final List<PieSlice> allSlices;
  final List<PieSlice> visibleSlices;
  final double total;
  final Offset center;
  final double outerRadius;
  final double innerRadius;
  final double padAngle;
  final double startAngle;
  final double sweepAngle;
  final double explodeDistance;
  final bool showBadges;
  final int? activeIndex;
  final double progress;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    if (visibleSlices.isEmpty || total <= 0) return;

    final animatedSweep = sweepAngle * progress;
    var cursor = startAngle;

    for (var i = 0; i < visibleSlices.length; i++) {
      final slice = visibleSlices[i];
      final origIndex = allSlices.indexOf(slice);
      final baseColor = theme.resolveColor(origIndex, override: slice.color);
      final isSelected = activeIndex == i;
      final isDimmed = activeIndex != null && !isSelected;

      final sliceFullSweep = (slice.value / total) * animatedSweep;
      final effectivePad = visibleSlices.length > 1
          ? math.min(padAngle, sliceFullSweep * 0.35)
          : 0.0;
      final aStart = cursor + effectivePad * 0.5;
      final aSweep = math.max(0.0, sliceFullSweep - effectivePad);
      cursor += sliceFullSweep;

      if (aSweep <= 0.001) continue;

      final midAngle = aStart + aSweep * 0.5;
      final shift = isSelected ? explodeDistance : 0.0;
      final c = Offset(
        center.dx + math.cos(midAngle) * shift,
        center.dy + math.sin(midAngle) * shift,
      );

      final path = Path();
      final outerRect = Rect.fromCircle(center: c, radius: outerRadius);
      if (innerRadius > 0.5) {
        final innerRect = Rect.fromCircle(center: c, radius: innerRadius);
        path
          ..arcTo(outerRect, aStart, aSweep, true)
          ..arcTo(innerRect, aStart + aSweep, -aSweep, false)
          ..close();
      } else {
        path
          ..moveTo(c.dx, c.dy)
          ..arcTo(outerRect, aStart, aSweep, false)
          ..close();
      }

      if (isSelected) {
        canvas.drawPath(
          path,
          Paint()
            ..color = applyOpacity(baseColor, 0.24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeJoin = StrokeJoin.round,
        );
      }

      canvas.drawPath(
        path,
        Paint()..color = isDimmed ? applyOpacity(baseColor, 0.45) : baseColor,
      );

      if (showBadges && progress > 0.8 && aSweep > 0.25) {
        final pct = ((slice.value / total) * 100).round();
        final badgeText = slice.badge ?? '$pct%';
        final painter = sharedChartTextCache.obtain(
          badgeText,
          theme.valueTextStyle.copyWith(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        );
        final r = innerRadius > 0
            ? (innerRadius + outerRadius) * 0.5
            : outerRadius * 0.64;
        painter.paint(
          canvas,
          Offset(
            c.dx + math.cos(midAngle) * r - painter.width * 0.5,
            c.dy + math.sin(midAngle) * r - painter.height * 0.5,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PieChartPainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.innerRadius != innerRadius ||
        old.outerRadius != outerRadius ||
        old.padAngle != padAngle ||
        old.sweepAngle != sweepAngle ||
        old.showBadges != showBadges ||
        old.theme != theme ||
        !listEquals(old.visibleSlices, visibleSlices);
  }
}
