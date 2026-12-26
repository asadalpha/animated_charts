import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/chart_data.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// A single conversion stage in [FunnelChart].
@immutable
class FunnelStage {
  /// Creates a funnel stage.
  const FunnelStage({
    required this.label,
    required this.value,
    this.color,
  });

  /// Stage display name (e.g., `"Visitors"`, `"Signups"`, `"Paid"`).
  final String label;

  /// Non-negative count/amount at this stage.
  final double value;

  /// Optional explicit color overriding the active palette.
  final Color? color;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FunnelStage &&
            other.label == label &&
            other.value == value &&
            other.color == color;
  }

  @override
  int get hashCode => Object.hash(label, value, color);
}

/// Animated conversion funnel chart with smooth trapezoid stages, inline
/// values, and automatic step-to-step conversion percentages.
class FunnelChart extends StatefulWidget {
  /// Creates a funnel chart.
  const FunnelChart({
    required this.stages,
    this.stageGap = 6.0,
    this.showConversion = true,
    this.valueFormatter,
    this.animation = const ChartAnimationConfig(staggerFraction: 0.30),
    this.semanticLabel,
    super.key,
  });

  /// Ordered stages from top (widest) to bottom (narrowest).
  final List<FunnelStage> stages;

  /// Vertical pixel gap between consecutive trapezoid stages.
  final double stageGap;

  /// Displays conversion % relative to the first stage.
  final bool showConversion;

  /// Optional formatter for stage numeric values.
  final ChartValueFormatter? valueFormatter;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<FunnelChart> createState() => _FunnelChartState();
}

class _FunnelChartState extends State<FunnelChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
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
  void didUpdateWidget(FunnelChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.stages, widget.stages)) {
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

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final count = widget.stages.length;

    return Semantics(
      label: widget.semanticLabel ?? 'Funnel chart with $count stages',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 240,
          );
          final stageH = count == 0
              ? 0.0
              : (size.height - widget.stageGap * (count - 1)) / count;

          void updateAt(Offset pos) {
            if (count == 0 || stageH <= 0) return;
            final idx = (pos.dy / (stageH + widget.stageGap))
                .floor()
                .clamp(0, count - 1);
            if (idx != _activeIndex.value) _activeIndex.value = idx;
          }

          return MouseRegion(
            onHover: (e) => updateAt(e.localPosition),
            onExit: (_) => _activeIndex.value = null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => updateAt(d.localPosition),
              onTapUp: (_) => _activeIndex.value = null,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_controller, _activeIndex]),
                  builder: (context, _) {
                    return CustomPaint(
                      size: size,
                      painter: _FunnelPainter(
                        stages: widget.stages,
                        stageH: stageH,
                        stageGap: widget.stageGap,
                        showConversion: widget.showConversion,
                        valueFormatter:
                            widget.valueFormatter ?? defaultChartValueFormatter,
                        progress: animCurve.transform(_controller.value),
                        staggerFraction: widget.animation.staggerFraction,
                        activeIndex: _activeIndex.value,
                        theme: theme,
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FunnelPainter extends CustomPainter {
  const _FunnelPainter({
    required this.stages,
    required this.stageH,
    required this.stageGap,
    required this.showConversion,
    required this.valueFormatter,
    required this.progress,
    required this.staggerFraction,
    required this.activeIndex,
    required this.theme,
  });

  final List<FunnelStage> stages;
  final double stageH;
  final double stageGap;
  final bool showConversion;
  final ChartValueFormatter valueFormatter;
  final double progress;
  final double staggerFraction;
  final int? activeIndex;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final n = stages.length;
    if (n == 0 || stageH <= 0) return;

    final maxVal = stages.fold<double>(0.0, (m, s) => math.max(m, s.value));
    if (maxVal <= 0) return;

    final firstVal = stages.first.value > 0 ? stages.first.value : maxVal;
    final labelColW = math.min(110.0, size.width * 0.30);
    final barMaxW = math.max(40.0, size.width - labelColW - 12);
    final centerX = labelColW + 12 + barMaxW * 0.5;

    for (var i = 0; i < n; i++) {
      final s = stages[i];
      final itemP = staggeredProgress(
        progress: progress,
        index: i,
        count: n,
        staggerFraction: staggerFraction,
      );
      final topVal = s.value;
      final bottomVal = i + 1 < n ? stages[i + 1].value : s.value * 0.85;
      final topW = math.max(24.0, (topVal / maxVal) * barMaxW) * itemP;
      final botW = math.max(20.0, (bottomVal / maxVal) * barMaxW) * itemP;
      final yTop = i * (stageH + stageGap);
      final yBot = yTop + stageH;

      final color = theme.resolveColor(i, override: s.color);
      final isDimmed = activeIndex != null && activeIndex != i;

      final path = Path()
        ..moveTo(centerX - topW * 0.5, yTop)
        ..lineTo(centerX + topW * 0.5, yTop)
        ..lineTo(centerX + botW * 0.5, yBot)
        ..lineTo(centerX - botW * 0.5, yBot)
        ..close();

      canvas.drawPath(
        path,
        Paint()..color = isDimmed ? applyOpacity(color, 0.45) : color,
      );

      // Left stage label.
      final labelPainter = sharedChartTextCache.obtain(
        s.label,
        activeIndex == i ? theme.valueTextStyle : theme.labelTextStyle,
        maxWidth: labelColW,
      );
      labelPainter.paint(
        canvas,
        Offset(
          labelColW - labelPainter.width,
          yTop + (stageH - labelPainter.height) * 0.5,
        ),
      );

      // Value + optional conversion percentage (centered when wide enough,
      // otherwise placed cleanly to the right of the trapezoid).
      if (itemP > 0.65) {
        final pct = ((s.value / firstVal) * 100).round();
        final text = showConversion
            ? '${valueFormatter(s.value)}  ($pct%)'
            : valueFormatter(s.value);
        final whiteStyle = theme.valueTextStyle.copyWith(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        );
        final valPainter = sharedChartTextCache.obtain(text, whiteStyle);
        final narrowestWidth = math.min(topW, botW);
        final dy = yTop + (stageH - valPainter.height) * 0.5;
        if (valPainter.width + 16 <= narrowestWidth) {
          valPainter.paint(
            canvas,
            Offset(centerX - valPainter.width * 0.5, dy),
          );
        } else {
          final outsidePainter = sharedChartTextCache.obtain(
            text,
            theme.valueTextStyle.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          );
          final midHalf = (topW + botW) * 0.25;
          outsidePainter.paint(
            canvas,
            Offset(
              math.min(
                size.width - outsidePainter.width - 2,
                centerX + midHalf + 10,
              ),
              dy,
            ),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FunnelPainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.stageH != stageH ||
        old.theme != theme ||
        !listEquals(old.stages, stages);
  }
}
