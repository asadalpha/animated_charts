/// Maps continuous numeric values between a domain and a pixel range.
class LinearScale {
  /// Creates a linear scale.
  const LinearScale({
    required this.domainMin,
    required this.domainMax,
    required this.rangeMin,
    required this.rangeMax,
  });

  /// Start of the input data domain.
  final double domainMin;

  /// End of the input data domain.
  final double domainMax;

  /// Start of the output pixel range.
  final double rangeMin;

  /// End of the output pixel range.
  final double rangeMax;

  /// Projects a domain [value] into pixel space.
  double scale(double value) {
    final span = domainMax - domainMin;
    if (span.abs() < 1e-12) {
      return (rangeMin + rangeMax) * 0.5;
    }
    final t = (value - domainMin) / span;
    return rangeMin + t * (rangeMax - rangeMin);
  }

  /// Projects a pixel [position] back into domain space.
  double invert(double position) {
    final span = rangeMax - rangeMin;
    if (span.abs() < 1e-12) {
      return (domainMin + domainMax) * 0.5;
    }
    final t = (position - rangeMin) / span;
    return domainMin + t * (domainMax - domainMin);
  }
}

/// Divides a pixel range into evenly spaced categorical bands.
class BandScale {
  /// Creates a categorical band scale for [count] items.
  const BandScale({
    required this.count,
    required this.rangeMin,
    required this.rangeMax,
    this.paddingInner = 0.28,
    this.paddingOuter = 0.14,
  });

  /// Number of discrete categories.
  final int count;

  /// Start of the output pixel range.
  final double rangeMin;

  /// End of the output pixel range.
  final double rangeMax;

  /// Fraction of each step reserved as space between neighboring bands.
  final double paddingInner;

  /// Fraction of a step reserved before the first and after the last band.
  final double paddingOuter;

  /// Total span of the output pixel range.
  double get _rangeSpan => rangeMax - rangeMin;

  /// Distance from the start of one band to the start of the next.
  double get step {
    if (count <= 0) return 0;
    final denominator = count - paddingInner + 2 * paddingOuter;
    if (denominator <= 0) return 0;
    return _rangeSpan / denominator;
  }

  /// Width/height occupied by a single band (excluding inner padding).
  double get bandwidth {
    if (count <= 0) return 0;
    return (step * (1 - paddingInner)).clamp(0.0, double.infinity);
  }

  /// Leading pixel coordinate of band [index].
  double startOf(int index) {
    if (count <= 0) return rangeMin;
    return rangeMin + (paddingOuter + index) * step;
  }

  /// Center pixel coordinate of band [index].
  double centerOf(int index) => startOf(index) + bandwidth * 0.5;

  /// Returns the index whose band center is closest to [position].
  int nearestIndex(double position) {
    if (count <= 1) return 0;
    final s = step;
    if (s.abs() < 1e-12) return 0;
    final raw =
        ((position - rangeMin) / s) - paddingOuter - (1 - paddingInner) * 0.5;
    return raw.round().clamp(0, count - 1);
  }
}
