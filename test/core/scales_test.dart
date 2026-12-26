import 'package:animated_charts/animated_charts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LinearScale', () {
    test('projects domain to range and inverts accurately', () {
      const scale = LinearScale(
        domainMin: 0,
        domainMax: 100,
        rangeMin: 200,
        rangeMax: 0,
      );
      expect(scale.scale(0), 200);
      expect(scale.scale(50), 100);
      expect(scale.scale(100), 0);
      expect(scale.invert(100), 50);
    });

    test('handles zero-span domain without NaN', () {
      const scale = LinearScale(
        domainMin: 42,
        domainMax: 42,
        rangeMin: 10,
        rangeMax: 110,
      );
      expect(scale.scale(42), 60);
      expect(scale.invert(60).isFinite, isTrue);
    });
  });

  group('BandScale', () {
    test('computes monotonic bands and nearest index', () {
      const scale = BandScale(
        count: 4,
        rangeMin: 0,
        rangeMax: 400,
        paddingInner: 0.2,
        paddingOuter: 0.1,
      );
      expect(scale.bandwidth, greaterThan(0));
      expect(scale.centerOf(0), lessThan(scale.centerOf(1)));
      expect(scale.nearestIndex(scale.centerOf(2)), 2);
      expect(scale.nearestIndex(-100), 0);
      expect(scale.nearestIndex(9999), 3);
    });

    test('handles empty count safely', () {
      const scale = BandScale(count: 0, rangeMin: 0, rangeMax: 100);
      expect(scale.bandwidth, 0);
      expect(scale.nearestIndex(50), 0);
    });
  });
}
