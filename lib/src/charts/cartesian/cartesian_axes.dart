import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../core/chart_data.dart';
import '../../core/curves.dart';
import '../../core/formatters.dart';
import '../../core/render_cache.dart';
import '../../core/scales.dart';
import '../../theme/chart_theme.dart';

/// Paints shared horizontal gridlines, Y-axis ticks, X-axis category labels,
/// and optional reference line strokes for cartesian charts.
///
/// Call [paintReferenceLineBadges] after drawing series strokes if you want
/// threshold pill labels to sit cleanly on top of lines and glows.
void paintCartesianAxes({
  required Canvas canvas,
  required Rect plotRect,
  required List<double> yTicks,
  required LinearScale yScale,
  required ChartAxisConfig yAxis,
  required ChartAxisConfig xAxis,
  required List<String> labels,
  required double Function(int index) xPositionOf,
  required ChartThemeData theme,
  List<ReferenceLine> referenceLines = const [],
  bool drawReferenceBadges = false,
}) {
  final gridPaint = Paint()
    ..color = theme.gridColor
    ..strokeWidth = 1
    ..style = PaintingStyle.stroke;

  final axisLinePaint = Paint()
    ..color = theme.axisLineColor
    ..strokeWidth = 1
    ..style = PaintingStyle.stroke;

  final yFormatter = yAxis.labelFormatter ?? defaultChartValueFormatter;

  // Horizontal gridlines & Y-axis labels.
  for (final tick in yTicks) {
    final y = yScale.scale(tick);
    if (yAxis.showGrid) {
      final start = Offset(plotRect.left, y);
      final end = Offset(plotRect.right, y);
      if (yAxis.gridDashed) {
        drawDashedLine(canvas, start, end, gridPaint);
      } else {
        canvas.drawLine(start, end, gridPaint);
      }
    }

    if (yAxis.showLabels) {
      final painter = sharedChartTextCache.obtain(
        yFormatter(tick),
        theme.labelTextStyle,
      );
      painter.paint(
        canvas,
        Offset(plotRect.left - painter.width - 8, y - painter.height * 0.5),
      );
    }
  }

  // Optional vertical gridlines & X-axis category labels (auto-thinned so labels don't overlap).
  if (labels.isNotEmpty) {
    final maxLabels = math.max(2, (plotRect.width / 52).floor());
    final step =
        labels.length <= maxLabels ? 1 : (labels.length / maxLabels).ceil();

    for (var i = 0; i < labels.length; i++) {
      final x = xPositionOf(i);
      if (xAxis.showGrid) {
        final start = Offset(x, plotRect.top);
        final end = Offset(x, plotRect.bottom);
        if (xAxis.gridDashed) {
          drawDashedLine(canvas, start, end, gridPaint);
        } else {
          canvas.drawLine(start, end, gridPaint);
        }
      }

      if (xAxis.showLabels && (i % step == 0 || i == labels.length - 1)) {
        final painter = sharedChartTextCache.obtain(
          labels[i],
          theme.labelTextStyle,
        );
        final dx = (x - painter.width * 0.5)
            .clamp(
              0.0,
              math.max<double>(0.0, plotRect.right + 16 - painter.width),
            )
            .toDouble();
        painter.paint(canvas, Offset(dx, plotRect.bottom + 8));
      }
    }
  }

  // Optional solid baseline rules.
  if (xAxis.showAxisLine) {
    canvas.drawLine(
      Offset(plotRect.left, plotRect.bottom),
      Offset(plotRect.right, plotRect.bottom),
      axisLinePaint,
    );
  }
  if (yAxis.showAxisLine) {
    canvas.drawLine(
      Offset(plotRect.left, plotRect.top),
      Offset(plotRect.left, plotRect.bottom),
      axisLinePaint,
    );
  }

  // Reference threshold strokes behind data series.
  for (final ref in referenceLines) {
    final y = yScale.scale(ref.value);
    if (y < plotRect.top - 1 || y > plotRect.bottom + 1) continue;
    final refColor = ref.color ?? theme.crosshairColor;
    final refPaint = Paint()
      ..color = applyOpacity(refColor, 0.85)
      ..strokeWidth = ref.strokeWidth
      ..style = PaintingStyle.stroke;

    final start = Offset(plotRect.left, y);
    final end = Offset(plotRect.right, y);
    if (ref.dashed) {
      drawDashedLine(canvas, start, end, refPaint, dashLength: 5, gapLength: 4);
    } else {
      canvas.drawLine(start, end, refPaint);
    }

    if (drawReferenceBadges) {
      _paintReferenceBadge(canvas, plotRect, y, ref, refColor, theme);
    }
  }
}

/// Paints pill badges for [referenceLines] cleanly above plotted series so
/// labels stay readable even when crossing lines or glow effects.
void paintReferenceLineBadges({
  required Canvas canvas,
  required Rect plotRect,
  required LinearScale yScale,
  required ChartThemeData theme,
  required List<ReferenceLine> referenceLines,
}) {
  for (final ref in referenceLines) {
    if (ref.label == null || ref.label!.isEmpty) continue;
    final y = yScale.scale(ref.value);
    if (y < plotRect.top - 1 || y > plotRect.bottom + 1) continue;
    final refColor = ref.color ?? theme.crosshairColor;
    _paintReferenceBadge(canvas, plotRect, y, ref, refColor, theme);
  }
}

void _paintReferenceBadge(
  Canvas canvas,
  Rect plotRect,
  double y,
  ReferenceLine ref,
  Color refColor,
  ChartThemeData theme,
) {
  if (ref.label == null || ref.label!.isEmpty) return;
  final style = theme.labelTextStyle.copyWith(
    color: refColor,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
  );
  final painter = sharedChartTextCache.obtain(ref.label!, style);
  const padX = 6.0;
  const padY = 2.0;
  final badgeWidth = painter.width + padX * 2;
  final badgeHeight = painter.height + padY * 2;
  final left = ref.labelAlignment == ReferenceLineAlignment.left
      ? plotRect.left + 4
      : plotRect.right - badgeWidth - 2;
  final top = (y - badgeHeight * 0.5)
      .clamp(
        plotRect.top - 6,
        math.max<double>(plotRect.top - 6, plotRect.bottom - badgeHeight),
      )
      .toDouble();

  final pill = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, top, badgeWidth, badgeHeight),
    const Radius.circular(6),
  );
  canvas.drawRRect(
    pill,
    Paint()..color = applyOpacity(theme.tooltipBackground, 0.94),
  );
  canvas.drawRRect(
    pill,
    Paint()
      ..color = applyOpacity(refColor, 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1,
  );
  painter.paint(canvas, Offset(left + padX, top + padY));
}

/// Paints a vertical crosshair line at [x] within [plotRect].
void paintVerticalCrosshair({
  required Canvas canvas,
  required Rect plotRect,
  required double x,
  required ChartThemeData theme,
}) {
  final paint = Paint()
    ..color = applyOpacity(theme.crosshairColor, 0.45)
    ..strokeWidth = 1.2
    ..style = PaintingStyle.stroke;
  drawDashedLine(
    canvas,
    Offset(x, plotRect.top),
    Offset(x, plotRect.bottom),
    paint,
    dashLength: 4,
    gapLength: 3,
  );
}
