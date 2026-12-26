import 'package:animated_charts/animated_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('computeNiceTicks', () {
    test('generates covering nice ticks for positive range', () {
      final res = computeNiceTicks(3, 97, targetCount: 5, includeZero: true);
      expect(res.min, lessThanOrEqualTo(0));
      expect(res.max, greaterThanOrEqualTo(97));
      expect(res.step, greaterThan(0));
      expect(res.ticks.length, greaterThanOrEqualTo(3));
    });

    test('handles constant zero and constant positive series', () {
      final zeros = computeNiceTicks(0, 0);
      expect(zeros.min, lessThan(zeros.max));
      expect(zeros.ticks.every((t) => t.isFinite), isTrue);

      final flat = computeNiceTicks(50, 50, includeZero: true);
      expect(flat.min, lessThanOrEqualTo(0));
      expect(flat.max, greaterThan(50));
    });

    test('handles negative values cleanly', () {
      final res = computeNiceTicks(-45, 25, targetCount: 5);
      expect(res.min, lessThanOrEqualTo(-45));
      expect(res.max, greaterThanOrEqualTo(25));
      expect(res.ticks, contains(0.0));
    });
  });

  group('formatCompactNumber', () {
    test('formats K, M, B, and integers concisely', () {
      expect(formatCompactNumber(0), '0');
      expect(formatCompactNumber(42), '42');
      expect(formatCompactNumber(1500), '1.5K');
      expect(formatCompactNumber(2000000), '2M');
      expect(formatCompactNumber(-3400000000), '-3.4B');
      expect(formatCompactNumber(double.nan), '—');
    });
  });
}
