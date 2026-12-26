import 'dart:math' as math;
import 'dart:ui';

/// Interpolation curve style used for line and area paths.
enum ChartCurve {
  /// Straight line segments connecting consecutive points.
  linear,

  /// Fritsch-Carlson monotone cubic spline that avoids overshooting extrema.
  smooth,

  /// Horizontal step then vertical transition at the midpoint.
  step,

  /// Vertical transition immediately, then horizontal step.
  stepBefore,

  /// Horizontal step first, then vertical transition at the next point.
  stepAfter,
}

/// Builds an open [Path] connecting [points] using [curve].
Path buildCurvePath(List<Offset> points, ChartCurve curve) {
  final path = Path();
  if (points.isEmpty) return path;

  path.moveTo(points.first.dx, points.first.dy);
  if (points.length == 1) return path;

  _appendCurveSegments(path, points, curve);
  return path;
}

void _appendCurveSegments(Path path, List<Offset> points, ChartCurve curve) {
  switch (curve) {
    case ChartCurve.linear:
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
    case ChartCurve.step:
      for (var i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final curr = points[i];
        final midX = (prev.dx + curr.dx) * 0.5;
        path
          ..lineTo(midX, prev.dy)
          ..lineTo(midX, curr.dy)
          ..lineTo(curr.dx, curr.dy);
      }
    case ChartCurve.stepBefore:
      for (var i = 1; i < points.length; i++) {
        final curr = points[i];
        path
          ..lineTo(points[i - 1].dx, curr.dy)
          ..lineTo(curr.dx, curr.dy);
      }
    case ChartCurve.stepAfter:
      for (var i = 1; i < points.length; i++) {
        final prev = points[i - 1];
        final curr = points[i];
        path
          ..lineTo(curr.dx, prev.dy)
          ..lineTo(curr.dx, curr.dy);
      }
    case ChartCurve.smooth:
      _appendMonotoneCubic(path, points);
  }
}

/// Fritsch-Carlson monotone cubic Hermite spline interpolation.
///
/// Guarantees no overshoot between neighboring points with differing slopes.
void _appendMonotoneCubic(Path path, List<Offset> points) {
  final n = points.length;
  if (n == 2) {
    path.lineTo(points[1].dx, points[1].dy);
    return;
  }

  final dx = List<double>.filled(n - 1, 0);
  final dy = List<double>.filled(n - 1, 0);
  final m = List<double>.filled(n - 1, 0);

  for (var i = 0; i < n - 1; i++) {
    dx[i] = points[i + 1].dx - points[i].dx;
    dy[i] = points[i + 1].dy - points[i].dy;
    m[i] = dx[i] == 0 ? 0 : dy[i] / dx[i];
  }

  final tangents = List<double>.filled(n, 0);
  tangents[0] = m[0];
  tangents[n - 1] = m[n - 2];

  for (var i = 1; i < n - 1; i++) {
    if (m[i - 1] * m[i] <= 0) {
      tangents[i] = 0;
    } else {
      tangents[i] = (m[i - 1] + m[i]) * 0.5;
    }
  }

  // Clamp tangents to maintain monotonicity.
  for (var i = 0; i < n - 1; i++) {
    if (m[i] == 0) {
      tangents[i] = 0;
      tangents[i + 1] = 0;
    } else {
      final alpha = tangents[i] / m[i];
      final beta = tangents[i + 1] / m[i];
      final mag = alpha * alpha + beta * beta;
      if (mag > 9) {
        final tau = 3 / math.sqrt(mag);
        tangents[i] = tau * alpha * m[i];
        tangents[i + 1] = tau * beta * m[i];
      }
    }
  }

  for (var i = 0; i < n - 1; i++) {
    final p0 = points[i];
    final p1 = points[i + 1];
    final step = dx[i] / 3;
    path.cubicTo(
      p0.dx + step,
      p0.dy + tangents[i] * step,
      p1.dx - step,
      p1.dy - tangents[i + 1] * step,
      p1.dx,
      p1.dy,
    );
  }
}

/// Builds a closed area [Path] between [points] and a flat [baselineY].
Path buildClosedAreaPath(
  List<Offset> points,
  ChartCurve curve,
  double baselineY,
) {
  final path = buildCurvePath(points, curve);
  if (points.length < 2) return path;

  path
    ..lineTo(points.last.dx, baselineY)
    ..lineTo(points.first.dx, baselineY)
    ..close();
  return path;
}

/// Builds a closed area [Path] between [upper] and [lower] point sequences.
///
/// Useful for stacked area charts where each band sits cleanly on top of the
/// previous series.
Path buildClosedAreaBetweenPaths(
  List<Offset> upper,
  List<Offset> lower,
  ChartCurve curve,
) {
  if (upper.length < 2 || lower.length < 2) return Path();

  final path = buildCurvePath(upper, curve);
  final reversedLower = lower.reversed.toList(growable: false);
  final lowerCurve = switch (curve) {
    ChartCurve.stepBefore => ChartCurve.stepAfter,
    ChartCurve.stepAfter => ChartCurve.stepBefore,
    _ => curve,
  };

  path.lineTo(reversedLower.first.dx, reversedLower.first.dy);
  _appendCurveSegments(path, reversedLower, lowerCurve);
  path.close();
  return path;
}

/// Draws a dashed straight line between [start] and [end] using direct vector
/// math (avoids allocating `PathMetrics` for gridlines and crosshairs).
void drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  double dashLength = 4.0,
  double gapLength = 4.0,
}) {
  final dx = end.dx - start.dx;
  final dy = end.dy - start.dy;
  final total = math.sqrt(dx * dx + dy * dy);
  if (total <= 0.001 || dashLength <= 0 || gapLength < 0) {
    canvas.drawLine(start, end, paint);
    return;
  }

  final ux = dx / total;
  final uy = dy / total;
  final stride = dashLength + gapLength;
  var dist = 0.0;
  while (dist < total) {
    final segEnd = math.min(dist + dashLength, total);
    canvas.drawLine(
      Offset(start.dx + ux * dist, start.dy + uy * dist),
      Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
      paint,
    );
    dist += stride;
  }
}

/// Draws a dashed version of [source] onto [canvas] using [paint].
void drawDashedPath(
  Canvas canvas,
  Path source,
  Paint paint, {
  double dashLength = 6.0,
  double gapLength = 4.0,
}) {
  if (dashLength <= 0 || gapLength < 0) {
    canvas.drawPath(source, paint);
    return;
  }

  for (final metric in source.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + dashLength, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance += dashLength + gapLength;
    }
  }
}

/// Draws a lightweight, GPU-friendly soft glow beneath [path] using layered
/// translucent strokes instead of an expensive offscreen `MaskFilter.blur` pass.
void drawSoftGlowPath(
  Canvas canvas,
  Path path,
  Color color,
  double strokeWidth, {
  double sigma = 6.0,
}) {
  final outer = Paint()
    ..color = color.withAlpha(26)
    ..strokeWidth = strokeWidth + sigma * 1.9
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  final inner = Paint()
    ..color = color.withAlpha(52)
    ..strokeWidth = strokeWidth + sigma * 0.9
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  canvas
    ..drawPath(path, outer)
    ..drawPath(path, inner);
}

/// Extracts the leading [progress] fraction (`0.0..1.0`) of [source].
Path extractPartialPath(Path source, double progress) {
  final clamped = progress.clamp(0.0, 1.0);
  if (clamped >= 1.0) return source;
  if (clamped <= 0.0) return Path();

  final out = Path();
  for (final metric in source.computeMetrics()) {
    out.addPath(metric.extractPath(0, metric.length * clamped), Offset.zero);
  }
  return out;
}
