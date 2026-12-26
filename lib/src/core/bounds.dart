import 'dart:ui';

/// Padding insets reserved around a chart's plot area for axes and labels.
class ChartInsets {
  /// Creates chart plot insets.
  const ChartInsets({
    this.top = 12,
    this.right = 16,
    this.bottom = 28,
    this.left = 44,
  });

  /// Zero insets.
  static const ChartInsets zero = ChartInsets(
    top: 0,
    right: 0,
    bottom: 0,
    left: 0,
  );

  /// Space above the plot area.
  final double top;

  /// Space to the right of the plot area.
  final double right;

  /// Space below the plot area (typically for X-axis labels).
  final double bottom;

  /// Space to the left of the plot area (typically for Y-axis labels).
  final double left;

  /// Horizontal inset total.
  double get horizontal => left + right;

  /// Vertical inset total.
  double get vertical => top + bottom;

  /// Returns the inner plot rectangle for a canvas of [size].
  Rect deflateSize(Size size) {
    final width = (size.width - horizontal).clamp(0.0, double.infinity);
    final height = (size.height - vertical).clamp(0.0, double.infinity);
    return Rect.fromLTWH(left, top, width, height);
  }

  /// Returns a copy with overridden fields.
  ChartInsets copyWith({
    double? top,
    double? right,
    double? bottom,
    double? left,
  }) {
    return ChartInsets(
      top: top ?? this.top,
      right: right ?? this.right,
      bottom: bottom ?? this.bottom,
      left: left ?? this.left,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChartInsets &&
            other.top == top &&
            other.right == right &&
            other.bottom == bottom &&
            other.left == left;
  }

  @override
  int get hashCode => Object.hash(top, right, bottom, left);
}
