import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/formatters.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// Color band stop used in segmented [GaugeChart] arcs.
@immutable
class GaugeSegment {
  /// Creates a threshold segment running up to [upTo] (normalized `0.0..1.0`
  /// fraction of the gauge range).
  const GaugeSegment({
    required this.upTo,
    required this.color,
  });

  /// Normalized upper boundary (`0.0..1.0`).
  final double upTo;

  /// Segment stroke color.
  final Color color;
}

/// Animated radial arc gauge for KPI scores, CPU/memory utilization, SLA
/// meters, and goal progress.
class GaugeChart extends StatefulWidget {
  /// Creates a gauge chart.
  const GaugeChart({
    required this.value,
    this.minValue = 0,
    this.maxValue = 100,
    this.label,
    this.startAngle = math.pi * 0.78,
    this.sweepAngle = math.pi * 1.44,
    this.strokeWidth = 14,
    this.color,
    this.segments = const [],
    this.glow = true,
    this.showTicks = true,
    this.valueFormatter,
    this.centerBuilder,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Current numeric reading.
  final double value;

  /// Lower gauge bound.
  final double minValue;

  /// Upper gauge bound.
  final double maxValue;

  /// Optional subtitle rendered below the numeric value.
  final String? label;

  /// Arc start angle in radians.
  final double startAngle;

  /// Total angular sweep in radians (`math.pi` = semicircle, `1.44 * pi` = speedometer).
  final double sweepAngle;

  /// Thickness of the arc track.
  final double strokeWidth;

  /// Explicit fill color overriding the active palette.
  final Color? color;

  /// Optional color bands overriding [color] based on current progress.
  final List<GaugeSegment> segments;

  /// Adds a soft layered halo under the active arc.
  final bool glow;

  /// Draws subtle tick marks along the inner perimeter.
  final bool showTicks;

  /// Custom numeric formatter for the animated center reading.
  final String Function(double value)? valueFormatter;

  /// Optional custom center widget builder.
  final Widget Function(BuildContext context, double animatedValue)?
      centerBuilder;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<GaugeChart> createState() => _GaugeChartState();
}

class _GaugeChartState extends State<GaugeChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _hasStarted = false;
  double _fromValue = 0;

  @override
  void initState() {
    super.initState();
    _fromValue = widget.minValue;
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
  void didUpdateWidget(GaugeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _fromValue = oldWidget.value;
      if (shouldAnimateChart(context, widget.animation)) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 1;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final span = math.max(1e-9, widget.maxValue - widget.minValue);
    final formatter = widget.valueFormatter ?? formatCompactNumber;

    return Semantics(
      label: widget.semanticLabel ??
          'Gauge ${formatter(widget.value)} of ${formatter(widget.maxValue)}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 220,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 180,
          );

          return RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = animCurve.transform(_controller.value);
                final currentValue =
                    _fromValue + (widget.value - _fromValue) * t;
                final ratio =
                    ((currentValue - widget.minValue) / span).clamp(0.0, 1.0);

                Color activeColor = widget.color ?? theme.resolveColor(0);
                for (final seg in widget.segments) {
                  if (ratio <= seg.upTo) {
                    activeColor = seg.color;
                    break;
                  }
                }

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: size,
                      painter: _GaugePainter(
                        ratio: ratio,
                        startAngle: widget.startAngle,
                        sweepAngle: widget.sweepAngle,
                        strokeWidth: widget.strokeWidth,
                        activeColor: activeColor,
                        trackColor: theme.gridColor,
                        tickColor: theme.axisLineColor,
                        glow: widget.glow,
                        showTicks: widget.showTicks,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: widget.centerBuilder != null
                          ? widget.centerBuilder!(context, currentValue)
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatter(currentValue),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.8,
                                        color: theme.valueTextStyle.color,
                                      ),
                                ),
                                if (widget.label != null)
                                  Text(
                                    widget.label!,
                                    style: theme.labelTextStyle,
                                  ),
                              ],
                            ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter({
    required this.ratio,
    required this.startAngle,
    required this.sweepAngle,
    required this.strokeWidth,
    required this.activeColor,
    required this.trackColor,
    required this.tickColor,
    required this.glow,
    required this.showTicks,
  });

  final double ratio;
  final double startAngle;
  final double sweepAngle;
  final double strokeWidth;
  final Color activeColor;
  final Color trackColor;
  final Color tickColor;
  final bool glow;
  final bool showTicks;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.max(
      16.0,
      math.min(size.width, size.height) * 0.5 - strokeWidth - 6,
    );
    final center = Offset(size.width * 0.5, size.height * 0.54);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Background track.
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = trackColor
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    // Inner ticks.
    if (showTicks) {
      final tickPaint = Paint()
        ..color = tickColor
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      const tickCount = 12;
      final rOuter = radius - strokeWidth * 0.85;
      final rInner = rOuter - 5;
      for (var i = 0; i <= tickCount; i++) {
        final a = startAngle + (i / tickCount) * sweepAngle;
        canvas.drawLine(
          Offset(
            center.dx + math.cos(a) * rInner,
            center.dy + math.sin(a) * rInner,
          ),
          Offset(
            center.dx + math.cos(a) * rOuter,
            center.dy + math.sin(a) * rOuter,
          ),
          tickPaint,
        );
      }
    }

    final activeSweep = sweepAngle * ratio;
    if (activeSweep <= 0.001) return;

    if (glow) {
      canvas.drawArc(
        rect,
        startAngle,
        activeSweep,
        false,
        Paint()
          ..color = applyOpacity(activeColor, 0.16)
          ..strokeWidth = strokeWidth + 10
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    canvas.drawArc(
      rect,
      startAngle,
      activeSweep,
      false,
      Paint()
        ..color = activeColor
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) {
    return old.ratio != ratio ||
        old.activeColor != activeColor ||
        old.strokeWidth != strokeWidth ||
        old.trackColor != trackColor;
  }
}
