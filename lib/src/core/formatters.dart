/// Formats large numeric values compactly (e.g., `1200` -> `1.2K`).
String formatCompactNumber(double value, {int decimals = 1}) {
  if (!value.isFinite) return '—';
  final abs = value.abs();
  final sign = value < 0 ? '-' : '';

  String trimZero(double v, int digits) {
    final fixed = v.toStringAsFixed(digits);
    if (!fixed.contains('.')) return fixed;
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  if (abs >= 1e9) {
    return '$sign${trimZero(abs / 1e9, decimals)}B';
  }
  if (abs >= 1e6) {
    return '$sign${trimZero(abs / 1e6, decimals)}M';
  }
  if (abs >= 1e3) {
    return '$sign${trimZero(abs / 1e3, decimals)}K';
  }
  if ((abs - abs.roundToDouble()).abs() < 1e-6) {
    return '$sign${abs.round()}';
  }
  if (abs >= 10) {
    return '$sign${trimZero(abs, 1)}';
  }
  return '$sign${trimZero(abs, 2)}';
}

/// Default numeric formatter for tooltips and axis labels.
String defaultChartValueFormatter(double value) => formatCompactNumber(value);
