import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/curves.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';

/// Compact, zero-axes inline chart designed for KPI cards, table rows, and
/// dense dashboards.
///
/// Automatically respects [ChartProvider] palettes and reduced-motion settings.
///
/// ```dart
/// SparklineChart(
///   values: const [12, 18, 15, 24, 22, 31, 38],
///   height: 44,
///   showEndDot: true,
///   autoTrendColor: true,
/// )
/// ```
class SparklineChart extends StatefulWidget {
  /// Creates a compact sparkline chart.
  const SparklineChart({
    required this.values,
    this.color,
    this.autoTrendColor = false,
    this.curve = ChartCurve.smooth,
    this.strokeWidth = 2.0,
    this.fill = true,
    this.fillOpacity = 0.20,
    this.glow = false,
    this.showEndDot = true,
    this.height = 44.0,
    this.animation = const ChartAnimationConfig(),
    this.onActiveIndexChanged,
    this.semanticLabel,
    super.key,
  });

  /// Ordered numeric data points.
  final List<double> values;

  /// Explicit stroke/fill color overriding the active palette.
  final Color? color;

  /// When `true` and [color] is null, uses emerald when `last >= first` and
  /// rose when `last < first`.
  final bool autoTrendColor;

  /// Curve interpolation style.
  final ChartCurve curve;

  /// Line thickness.
  final double strokeWidth;

  /// Whether to render a subtle vertical gradient fill under the line.
  final bool fill;

  /// Top opacity of the gradient fill when [fill] is `true`.
  final double fillOpacity;

  /// Whether to render a soft blur glow beneath the line.
  final bool glow;

  /// Draws a highlighted indicator dot on the final value.
  final bool showEndDot;

  /// Preferred height when unconstrained.
  final double height;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Optional scrub callback fired on hover or drag.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<SparklineChart> createState() => _SparklineChartState();
}

class _SparklineChartState extends State<SparklineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _hasStarted = false;
  final ValueNotifier<int?> _activeIndex = ValueNotifier<int?>(null);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animation.duration ?? const Duration(milliseconds: 520),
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
  void didUpdateWidget(SparklineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.values, widget.values) ||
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

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    final animCurve = widget.animation.curve ?? theme.animationCurve;
    final isPositive =
        widget.values.length < 2 || widget.values.last >= widget.values.first;
    final resolvedColor = widget.color ??
        (widget.autoTrendColor
            ? (isPositive ? const Color(0xFF10B981) : const Color(0xFFF43F5E))
            : theme.resolveColor(0));

    return Semantics(
      label: widget.semanticLabel ??
          'Sparkline chart (${widget.values.length} points)',
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(
              constraints.maxWidth.isFinite ? constraints.maxWidth : 120,
              constraints.maxHeight.isFinite
                  ? constraints.maxHeight
                  : widget.height,
            );

            void updateAt(double dx) {
              if (widget.onActiveIndexChanged == null ||
                  widget.values.isEmpty) {
                return;
              }
              final t = (dx / math.max(1.0, size.width)).clamp(0.0, 1.0);
              final idx = (t * (widget.values.length - 1))
                  .round()
                  .clamp(0, widget.values.length - 1);
              if (idx != _activeIndex.value) {
                _activeIndex.value = idx;
                widget.onActiveIndexChanged!(idx);
              }
            }

            void clear() {
              if (_activeIndex.value != null) {
                _activeIndex.value = null;
                widget.onActiveIndexChanged?.call(null);
              }
            }

            return MouseRegion(
              onHover: widget.onActiveIndexChanged != null
                  ? (e) => updateAt(e.localPosition.dx)
                  : null,
              onExit:
                  widget.onActiveIndexChanged != null ? (_) => clear() : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: widget.onActiveIndexChanged != null
                    ? (d) => updateAt(d.localPosition.dx)
                    : null,
                onHorizontalDragEnd:
                    widget.onActiveIndexChanged != null ? (_) => clear() : null,
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_controller, _activeIndex]),
                    builder: (context, _) {
                      return CustomPaint(
                        size: size,
                        painter: _SparklinePainter(
                          values: widget.values,
                          color: resolvedColor,
                          curve: widget.curve,
                          strokeWidth: widget.strokeWidth,
                          fill: widget.fill,
                          fillOpacity: widget.fillOpacity,
                          glow: widget.glow,
                          showEndDot: widget.showEndDot,
                          progress: animCurve.transform(_controller.value),
                          activeIndex: _activeIndex.value,
                          haloSurface: theme.tooltipBackground,
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.color,
    required this.curve,
    required this.strokeWidth,
    required this.fill,
    required this.fillOpacity,
    required this.glow,
    required this.showEndDot,
    required this.progress,
    required this.activeIndex,
    required this.haloSurface,
  });

  final List<double> values;
  final Color color;
  final ChartCurve curve;
  final double strokeWidth;
  final bool fill;
  final double fillOpacity;
  final bool glow;
  final bool showEndDot;
  final double progress;
  final int? activeIndex;
  final Color haloSurface;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const pad = 4.0;
    final usableW = math.max(1.0, size.width - pad * 2);
    final usableH = math.max(1.0, size.height - pad * 2);

    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    for (final v in values) {
      if (!v.isFinite) continue;
      minVal = math.min(minVal, v);
      maxVal = math.max(maxVal, v);
    }
    if (!minVal.isFinite || !maxVal.isFinite) return;

    final span = (maxVal - minVal).abs() < 1e-9 ? 1.0 : maxVal - minVal;
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          values.length == 1
              ? size.width * 0.5
              : pad + (i / (values.length - 1)) * usableW,
          (maxVal - minVal).abs() < 1e-9
              ? size.height * 0.5
              : pad + (1 - (values[i] - minVal) / span) * usableH,
        ),
    ];

    if (points.length >= 2) {
      final path = buildCurvePath(points, curve);

      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          0,
          0,
          pad + usableW * progress + 6,
          size.height,
        ),
      );

      if (fill) {
        final area =
            buildClosedAreaPath(points, curve, size.height - pad * 0.5);
        final shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            applyOpacity(color, fillOpacity),
            applyOpacity(color, 0.0),
          ],
        ).createShader(Offset.zero & size);
        canvas.drawPath(area, Paint()..shader = shader);
      }

      if (glow) {
        drawSoftGlowPath(canvas, path, color, strokeWidth, sigma: 4.5);
      }

      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
      canvas.restore();
    }

    if (showEndDot && progress >= 0.92) {
      final end = points.last;
      canvas.drawCircle(end, 5.5, Paint()..color = applyOpacity(color, 0.22));
      canvas.drawCircle(end, 3.0, Paint()..color = color);
      canvas.drawCircle(
        end,
        3.0,
        Paint()
          ..color = haloSurface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    if (activeIndex != null && activeIndex! < points.length) {
      final pt = points[activeIndex!];
      canvas.drawCircle(pt, 6.0, Paint()..color = applyOpacity(color, 0.24));
      canvas.drawCircle(pt, 3.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.color != color ||
        old.curve != curve ||
        old.fill != fill ||
        old.glow != glow ||
        old.showEndDot != showEndDot ||
        !listEquals(old.values, values);
  }
}
