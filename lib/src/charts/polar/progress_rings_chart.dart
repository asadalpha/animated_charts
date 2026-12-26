import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../interaction/chart_legend.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// A single concentric ring in [ProgressRingsChart].
@immutable
class ProgressRingData {
  /// Creates a progress ring entry.
  const ProgressRingData({
    required this.label,
    required this.value,
    this.maxValue = 1.0,
    this.color,
  });

  /// Display label shown in the legend.
  final String label;

  /// Current progress value.
  final double value;

  /// Target value representing a full 360° ring.
  final double maxValue;

  /// Optional explicit ring color overriding the active palette.
  final Color? color;

  /// Clamped progress ratio (`0.0..1.0`).
  double get ratio => maxValue <= 0 ? 0 : (value / maxValue).clamp(0.0, 1.0);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ProgressRingData &&
            other.label == label &&
            other.value == value &&
            other.maxValue == maxValue &&
            other.color == color;
  }

  @override
  int get hashCode => Object.hash(label, value, maxValue, color);
}

/// Animated concentric activity rings inspired by wearable fitness dashboards.
class ProgressRingsChart extends StatefulWidget {
  /// Creates a concentric progress rings chart.
  const ProgressRingsChart({
    required this.rings,
    this.strokeWidth = 11.0,
    this.ringGap = 5.0,
    this.showLegend = true,
    this.centerBuilder,
    this.animation = const ChartAnimationConfig(staggerFraction: 0.25),
    this.semanticLabel,
    super.key,
  });

  /// Rings ordered from outermost to innermost.
  final List<ProgressRingData> rings;

  /// Thickness of each ring arc.
  final double strokeWidth;

  /// Pixel gap between adjacent rings.
  final double ringGap;

  /// Shows a compact legend summarizing each ring's completion percentage.
  final bool showLegend;

  /// Optional widget rendered inside the innermost ring.
  final Widget Function(BuildContext context)? centerBuilder;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<ProgressRingsChart> createState() => _ProgressRingsChartState();
}

class _ProgressRingsChartState extends State<ProgressRingsChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animation.duration ?? const Duration(milliseconds: 750),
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
  void didUpdateWidget(ProgressRingsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.rings, widget.rings)) {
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

    final chartArea = Semantics(
      label: widget.semanticLabel ??
          'Progress rings chart with ${widget.rings.length} rings',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 220,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 220,
          );
          return Stack(
            alignment: Alignment.center,
            children: [
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      size: size,
                      painter: _ProgressRingsPainter(
                        rings: widget.rings,
                        strokeWidth: widget.strokeWidth,
                        ringGap: widget.ringGap,
                        progress: animCurve.transform(_controller.value),
                        staggerFraction: widget.animation.staggerFraction,
                        theme: theme,
                      ),
                    );
                  },
                ),
              ),
              if (widget.centerBuilder != null) widget.centerBuilder!(context),
            ],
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
            for (var i = 0; i < widget.rings.length; i++)
              ChartLegendItem(
                id: widget.rings[i].label,
                label:
                    '${widget.rings[i].label} ${(widget.rings[i].ratio * 100).round()}%',
                color: theme.resolveColor(i, override: widget.rings[i].color),
              ),
          ],
        ),
      ],
    );
  }
}

class _ProgressRingsPainter extends CustomPainter {
  const _ProgressRingsPainter({
    required this.rings,
    required this.strokeWidth,
    required this.ringGap,
    required this.progress,
    required this.staggerFraction,
    required this.theme,
  });

  final List<ProgressRingData> rings;
  final double strokeWidth;
  final double ringGap;
  final double progress;
  final double staggerFraction;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final maxRadius =
        math.max(12.0, math.min(size.width, size.height) * 0.5 - strokeWidth);

    for (var i = 0; i < rings.length; i++) {
      final ring = rings[i];
      final radius = maxRadius - i * (strokeWidth + ringGap);
      if (radius <= 6) break;

      final color = theme.resolveColor(i, override: ring.color);
      final rect = Rect.fromCircle(center: center, radius: radius);

      // Subtle tinted track.
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = applyOpacity(color, 0.14)
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke,
      );

      final itemProgress = staggeredProgress(
        progress: progress,
        index: i,
        count: rings.length,
        staggerFraction: staggerFraction,
      );
      final sweep = math.pi * 2 * ring.ratio * itemProgress;
      if (sweep <= 0.001) continue;

      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_ProgressRingsPainter old) {
    return old.progress != progress ||
        old.strokeWidth != strokeWidth ||
        old.ringGap != ringGap ||
        old.theme != theme ||
        !listEquals(old.rings, rings);
  }
}
