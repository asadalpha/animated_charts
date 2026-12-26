import 'dart:math' as math;

/// Result of [computeNiceTicks].
class NiceScaleResult {
  /// Creates a nice scale result.
  const NiceScaleResult({
    required this.min,
    required this.max,
    required this.step,
    required this.ticks,
  });

  /// Lower bound aligned with the first tick.
  final double min;

  /// Upper bound aligned with the last tick.
  final double max;

  /// Spacing between consecutive ticks.
  final double step;

  /// Ordered tick values from [min] to [max].
  final List<double> ticks;
}

/// Computes human-readable tick marks using Heckbert's "nice numbers" algorithm.
NiceScaleResult computeNiceTicks(
  double min,
  double max, {
  int targetCount = 5,
  bool includeZero = false,
}) {
  final safeTarget = math.max(2, targetCount);

  var lo = min.isFinite ? min : 0.0;
  var hi = max.isFinite ? max : 10.0;

  if (lo > hi) {
    final tmp = lo;
    lo = hi;
    hi = tmp;
  }

  // Handle flat / constant series gracefully (with breathing room above/below).
  if ((hi - lo).abs() < 1e-9) {
    if (lo.abs() < 1e-9) {
      lo = 0;
      hi = 10;
    } else if (lo > 0) {
      lo = includeZero ? 0 : lo * 0.8;
      hi = hi * 1.2;
    } else {
      hi = includeZero ? 0 : hi * 0.8;
      lo = lo * 1.2;
    }
  } else if (includeZero) {
    lo = math.min(lo, 0.0);
    hi = math.max(hi, 0.0);
  }

  final range = _niceNumber(hi - lo, round: false);
  final step = _niceNumber(range / (safeTarget - 1), round: true);
  final niceMin = (lo / step).floor() * step;
  final niceMax = (hi / step).ceil() * step;

  final ticks = <double>[];
  final count = ((niceMax - niceMin) / step).round();
  for (var i = 0; i <= count; i++) {
    final raw = niceMin + i * step;
    // Snap near-zero floating point noise (e.g. -2.2e-16) cleanly to 0.
    ticks.add(raw.abs() < step * 1e-9 ? 0.0 : raw);
  }

  return NiceScaleResult(
    min: ticks.first,
    max: ticks.last,
    step: step,
    ticks: ticks,
  );
}

double _niceNumber(double value, {required bool round}) {
  if (value <= 0) return 1;
  final exp = (math.log(value) / math.ln10).floor();
  final fraction = value / math.pow(10, exp);

  double niceFraction;
  if (round) {
    if (fraction < 1.5) {
      niceFraction = 1;
    } else if (fraction < 3) {
      niceFraction = 2;
    } else if (fraction < 7) {
      niceFraction = 5;
    } else {
      niceFraction = 10;
    }
  } else {
    if (fraction <= 1) {
      niceFraction = 1;
    } else if (fraction <= 2) {
      niceFraction = 2;
    } else if (fraction <= 5) {
      niceFraction = 5;
    } else {
      niceFraction = 10;
    }
  }

  return niceFraction * math.pow(10, exp);
}
