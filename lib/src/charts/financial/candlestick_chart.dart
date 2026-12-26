import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../animation/chart_animation.dart';
import '../../core/bounds.dart';
import '../../core/chart_data.dart';
import '../../core/formatters.dart';
import '../../core/scales.dart';
import '../../core/ticks.dart';
import '../../interaction/chart_haptics.dart';
import '../../interaction/chart_scrubber.dart';
import '../../interaction/chart_tooltip.dart';
import '../../theme/chart_provider.dart';
import '../../theme/chart_theme.dart';
import '../cartesian/cartesian_axes.dart';

/// Single OHLC candle point used by [CandlestickChart].
@immutable
class CandlePoint {
  /// Creates an OHLC candlestick entry.
  const CandlePoint({
    required this.label,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
  });

  /// X-axis date/time label.
  final String label;

  /// Opening price.
  final double open;

  /// Period high price.
  final double high;

  /// Period low price.
  final double low;

  /// Closing price.
  final double close;

  /// Returns `true` when closing price is greater than or equal to opening.
  bool get isBullish => close >= open;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CandlePoint &&
            other.label == label &&
            other.open == open &&
            other.high == high &&
            other.low == low &&
            other.close == close;
  }

  @override
  int get hashCode => Object.hash(label, open, high, low, close);
}

/// Animated OHLC financial candlestick chart with bullish/bearish coloring,
/// dashed gridlines, vertical crosshair, and OHLC tooltip.
class CandlestickChart extends StatefulWidget {
  /// Creates a candlestick chart.
  const CandlestickChart({
    required this.candles,
    this.bullishColor = const Color(0xFF10B981),
    this.bearishColor = const Color(0xFFF43F5E),
    this.insets = const ChartInsets(top: 14, right: 14, bottom: 28, left: 50),
    this.showTooltip = true,
    this.interactive = true,
    this.valueFormatter,
    this.tooltipBuilder,
    this.onActiveIndexChanged,
    this.animation = const ChartAnimationConfig(),
    this.semanticLabel,
    super.key,
  });

  /// Ordered OHLC candle entries.
  final List<CandlePoint> candles;

  /// Color for rising candles (`close >= open`).
  final Color bullishColor;

  /// Color for falling candles (`close < open`).
  final Color bearishColor;

  /// Reserved padding around the plot area.
  final ChartInsets insets;

  /// Shows a floating OHLC tooltip while scrubbing.
  final bool showTooltip;

  /// Enables hover and drag scrubbing.
  final bool interactive;

  /// Optional price formatter for axis ticks and tooltips.
  final ChartValueFormatter? valueFormatter;

  /// Optional custom tooltip builder.
  final ChartTooltipBuilder? tooltipBuilder;

  /// Callback fired when the active candle index changes.
  final ValueChanged<int?>? onActiveIndexChanged;

  /// Entrance animation configuration.
  final ChartAnimationConfig animation;

  /// Accessibility label exposed via [Semantics].
  final String? semanticLabel;

  @override
  State<CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<CandlestickChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final ChartHapticController _haptics = ChartHapticController();
  final ValueNotifier<int?> _activeIndex = ValueNotifier<int?>(null);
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
  void didUpdateWidget(CandlestickChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.candles, widget.candles)) {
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
    final count = widget.candles.length;
    final formatter = widget.valueFormatter ?? defaultChartValueFormatter;

    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    for (final c in widget.candles) {
      minVal = math.min(minVal, math.min(c.low, math.min(c.open, c.close)));
      maxVal = math.max(maxVal, math.max(c.high, math.max(c.open, c.close)));
    }
    if (!minVal.isFinite || !maxVal.isFinite) {
      minVal = 0;
      maxVal = 100;
    }

    return Semantics(
      label: widget.semanticLabel ?? 'Candlestick chart ($count candles)',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(
            constraints.maxWidth.isFinite ? constraints.maxWidth : 340,
            constraints.maxHeight.isFinite ? constraints.maxHeight : 240,
          );
          final plotRect = widget.insets.deflateSize(size);
          final nice = computeNiceTicks(minVal, maxVal, targetCount: 5);
          final yScale = LinearScale(
            domainMin: nice.min,
            domainMax: nice.max,
            rangeMin: plotRect.bottom,
            rangeMax: plotRect.top,
          );
          final band = BandScale(
            count: count,
            rangeMin: plotRect.left,
            rangeMax: plotRect.right,
            paddingInner: 0.34,
            paddingOuter: 0.2,
          );

          void updateScrub(Offset pos) {
            if (count == 0) return;
            final idx = band.nearestIndex(pos.dx);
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
            if (idx == null || idx >= count) return null;
            final c = widget.candles[idx];
            final color =
                c.isBullish ? widget.bullishColor : widget.bearishColor;
            return ChartTooltipData(
              index: idx,
              title: c.label,
              entries: [
                ChartTooltipEntry(
                  label: 'O',
                  valueText: formatter(c.open),
                  color: color,
                ),
                ChartTooltipEntry(
                  label: 'H',
                  valueText: formatter(c.high),
                  color: color,
                ),
                ChartTooltipEntry(
                  label: 'L',
                  valueText: formatter(c.low),
                  color: color,
                ),
                ChartTooltipEntry(
                  label: 'C',
                  valueText: formatter(c.close),
                  color: color,
                ),
              ],
              anchor: Offset(band.centerOf(idx), yScale.scale(c.high)),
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
                  onScrubEnd: clear,
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_controller, _activeIndex]),
                      builder: (context, _) {
                        return CustomPaint(
                          size: size,
                          painter: _CandlestickPainter(
                            candles: widget.candles,
                            plotRect: plotRect,
                            yTicks: nice.ticks,
                            yScale: yScale,
                            band: band,
                            bullishColor: widget.bullishColor,
                            bearishColor: widget.bearishColor,
                            formatter: formatter,
                            progress: animCurve.transform(_controller.value),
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
                    builder: (context, idx, _) {
                      final tip = buildTooltip(idx);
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
  }
}

class _CandlestickPainter extends CustomPainter {
  const _CandlestickPainter({
    required this.candles,
    required this.plotRect,
    required this.yTicks,
    required this.yScale,
    required this.band,
    required this.bullishColor,
    required this.bearishColor,
    required this.formatter,
    required this.progress,
    required this.activeIndex,
    required this.theme,
  });

  final List<CandlePoint> candles;
  final Rect plotRect;
  final List<double> yTicks;
  final LinearScale yScale;
  final BandScale band;
  final Color bullishColor;
  final Color bearishColor;
  final ChartValueFormatter formatter;
  final double progress;
  final int? activeIndex;
  final ChartThemeData theme;

  @override
  void paint(Canvas canvas, Size size) {
    final labels = [for (final c in candles) c.label];
    paintCartesianAxes(
      canvas: canvas,
      plotRect: plotRect,
      yTicks: yTicks,
      yScale: yScale,
      yAxis: ChartAxisConfig(labelFormatter: formatter),
      xAxis: const ChartAxisConfig(showGrid: false),
      labels: labels,
      xPositionOf: band.centerOf,
      theme: theme,
    );

    if (candles.isEmpty) return;

    if (activeIndex != null && activeIndex! < candles.length) {
      paintVerticalCrosshair(
        canvas: canvas,
        plotRect: plotRect,
        x: band.centerOf(activeIndex!),
        theme: theme,
      );
    }

    final bodyW = math.max(3.0, math.min(24.0, band.bandwidth));
    final wickPaint = Paint()..strokeWidth = 1.6;
    final bodyPaint = Paint();

    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final reveal =
          ((progress * 1.35) - (i / math.max(1, candles.length)) * 0.35)
              .clamp(0.0, 1.0);
      if (reveal <= 0) continue;

      final baseColor = c.isBullish ? bullishColor : bearishColor;
      final dimmed = activeIndex != null && activeIndex != i;
      final color = dimmed ? applyOpacity(baseColor, 0.45) : baseColor;
      final cx = band.centerOf(i);

      final yOpen = yScale.scale(c.open);
      final yClose = yScale.scale(c.close);
      final yHigh = yScale.scale(c.high);
      final yLow = yScale.scale(c.low);
      final mid = (yOpen + yClose) * 0.5;

      wickPaint.color = color;
      canvas.drawLine(
        Offset(cx, mid + (yHigh - mid) * reveal),
        Offset(cx, mid + (yLow - mid) * reveal),
        wickPaint,
      );

      final top = mid + (math.min(yOpen, yClose) - mid) * reveal;
      final bottom = mid + (math.max(yOpen, yClose) - mid) * reveal;
      final rect = Rect.fromLTRB(
        cx - bodyW * 0.5,
        top,
        cx + bodyW * 0.5,
        math.max(top + 1.5, bottom),
      );
      bodyPaint.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2.5)),
        bodyPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CandlestickPainter old) {
    return old.progress != progress ||
        old.activeIndex != activeIndex ||
        old.plotRect != plotRect ||
        old.theme != theme ||
        !listEquals(old.candles, candles);
  }
}
