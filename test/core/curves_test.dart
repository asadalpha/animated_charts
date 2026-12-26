import 'package:animated_charts/animated_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildCurvePath', () {
    test('handles empty, single, and two-point inputs for all curves', () {
      for (final curve in ChartCurve.values) {
        expect(buildCurvePath(const [], curve).computeMetrics(), isEmpty);
        buildCurvePath(const [Offset(10, 20)], curve);
        final two = buildCurvePath(const [
          Offset(0, 10),
          Offset(50, 40),
        ], curve);
        expect(two.computeMetrics().first.length, greaterThan(0));
      }
    });

    test('monotone cubic spline avoids vertical overshoot on flat plateau', () {
      final pts = const [
        Offset(0, 100),
        Offset(40, 20),
        Offset(80, 20),
        Offset(120, 100),
      ];
      final path = buildCurvePath(pts, ChartCurve.smooth);
      final bounds = path.getBounds();
      expect(bounds.top, greaterThanOrEqualTo(19.5));
      expect(bounds.bottom, lessThanOrEqualTo(100.5));
    });

    test('builds closed area and stacked band paths cleanly', () {
      const upper = [Offset(0, 40), Offset(50, 20), Offset(100, 30)];
      const lower = [Offset(0, 80), Offset(50, 60), Offset(100, 70)];
      final area = buildClosedAreaPath(upper, ChartCurve.smooth, 100);
      expect(area.getBounds().bottom, closeTo(100, 0.5));

      final band = buildClosedAreaBetweenPaths(upper, lower, ChartCurve.smooth);
      expect(band.computeMetrics().length, 1);
    });

    test('extractPartialPath respects 0 and 1 bounds', () {
      final full = buildCurvePath(const [
        Offset(0, 0),
        Offset(100, 0),
      ], ChartCurve.linear);
      expect(extractPartialPath(full, 0).computeMetrics(), isEmpty);
      expect(
        extractPartialPath(full, 0.5).computeMetrics().first.length,
        closeTo(50, 0.5),
      );
      expect(
        extractPartialPath(full, 1).computeMetrics().first.length,
        closeTo(100, 0.5),
      );
    });
  });
}
