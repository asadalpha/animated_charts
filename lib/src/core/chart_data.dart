import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// A single numeric series plotted in cartesian charts (Line, Area, Bar).
@immutable
class ChartSeries {
  /// Creates a chart series.
  const ChartSeries({
    required this.id,
    required this.label,
    required this.values,
    this.color,
    this.strokeWidth = 2.5,
    this.dashed = false,
    this.showDots = false,
    this.dotRadius = 3.5,
    this.glow = false,
    this.glowBlurSigma = 6.0,
    this.fillOpacity = 0.24,
  });

  /// Stable unique identifier used for legend toggling and animation keys.
  final String id;

  /// Human-readable label shown in legends and tooltips.
  final String label;

  /// Ordered numeric values aligned with category labels on the X axis.
  final List<double> values;

  /// Optional explicit series color overriding the active palette color.
  final Color? color;

  /// Stroke width for line/area outlines.
  final double strokeWidth;

  /// Whether to render the series stroke as a dashed line.
  final bool dashed;

  /// Whether to draw circular markers at each data point.
  final bool showDots;

  /// Radius of data point markers when [showDots] is true.
  final double dotRadius;

  /// Whether to render a soft blur glow beneath the stroke.
  final bool glow;

  /// Sigma passed to `MaskFilter.blur` when [glow] is true.
  final double glowBlurSigma;

  /// Top opacity used for vertical gradient fills in area charts.
  final double fillOpacity;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChartSeries &&
            other.id == id &&
            other.label == label &&
            listEquals(other.values, values) &&
            other.color == color &&
            other.strokeWidth == strokeWidth &&
            other.dashed == dashed &&
            other.showDots == showDots &&
            other.dotRadius == dotRadius &&
            other.glow == glow &&
            other.glowBlurSigma == glowBlurSigma &&
            other.fillOpacity == fillOpacity;
  }

  @override
  int get hashCode => Object.hash(
        id,
        label,
        Object.hashAll(values),
        color,
        strokeWidth,
        dashed,
        showDots,
        dotRadius,
        glow,
        glowBlurSigma,
        fillOpacity,
      );
}

/// A single slice used by [PieChart] (including donut and partial sweep modes).
@immutable
class PieSlice {
  /// Creates a pie slice.
  const PieSlice({
    required this.id,
    required this.label,
    required this.value,
    this.color,
    this.badge,
  });

  /// Stable unique identifier.
  final String id;

  /// Display label shown in tooltips and legends.
  final String label;

  /// Non-negative numeric value determining arc angle.
  final double value;

  /// Optional explicit slice color overriding the active palette.
  final Color? color;

  /// Optional short badge text (e.g. "34%") rendered on or near the slice.
  final String? badge;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is PieSlice &&
            other.id == id &&
            other.label == label &&
            other.value == value &&
            other.color == color &&
            other.badge == badge;
  }

  @override
  int get hashCode => Object.hash(id, label, value, color, badge);
}

/// Horizontal placement for a [ReferenceLine] pill label.
enum ReferenceLineAlignment {
  /// Anchors the pill label near the leading edge of the plot.
  left,

  /// Anchors the pill label near the trailing edge of the plot.
  right,
}

/// Horizontal or vertical threshold line drawn across a cartesian plot.
@immutable
class ReferenceLine {
  /// Creates a reference line at [value].
  const ReferenceLine({
    required this.value,
    this.label,
    this.color,
    this.strokeWidth = 1.25,
    this.dashed = true,
    this.labelAlignment = ReferenceLineAlignment.right,
  });

  /// Domain value at which to draw the line.
  final double value;

  /// Optional text label anchored beside the line.
  final String? label;

  /// Optional line color (falls back to the theme's crosshair/accent color).
  final Color? color;

  /// Thickness of the reference line.
  final double strokeWidth;

  /// Whether the line should be dashed.
  final bool dashed;

  /// Horizontal placement of [label] (defaults to [ReferenceLineAlignment.right]).
  final ReferenceLineAlignment labelAlignment;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ReferenceLine &&
            other.value == value &&
            other.label == label &&
            other.color == color &&
            other.strokeWidth == strokeWidth &&
            other.dashed == dashed &&
            other.labelAlignment == labelAlignment;
  }

  @override
  int get hashCode =>
      Object.hash(value, label, color, strokeWidth, dashed, labelAlignment);
}

/// Formatter turning numeric axis ticks or tooltip values into text.
typedef ChartValueFormatter = String Function(double value);

/// Axis and gridline configuration shared by cartesian charts.
@immutable
class ChartAxisConfig {
  /// Creates an axis configuration.
  const ChartAxisConfig({
    this.showGrid = true,
    this.showLabels = true,
    this.showAxisLine = false,
    this.gridDashed = true,
    this.tickCount = 5,
    this.labelFormatter,
  });

  /// Whether to draw gridlines orthogonal to this axis.
  final bool showGrid;

  /// Whether to draw tick/category text labels.
  final bool showLabels;

  /// Whether to draw a baseline rule along the axis.
  final bool showAxisLine;

  /// Whether gridlines are dashed (`true`) or solid (`false`).
  final bool gridDashed;

  /// Desired number of numeric ticks (used for the value axis).
  final int tickCount;

  /// Optional custom number formatter for value ticks.
  final ChartValueFormatter? labelFormatter;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChartAxisConfig &&
            other.showGrid == showGrid &&
            other.showLabels == showLabels &&
            other.showAxisLine == showAxisLine &&
            other.gridDashed == gridDashed &&
            other.tickCount == tickCount &&
            other.labelFormatter == labelFormatter;
  }

  @override
  int get hashCode => Object.hash(
        showGrid,
        showLabels,
        showAxisLine,
        gridDashed,
        tickCount,
        labelFormatter,
      );
}

/// Computes `(min, max)` across [series], optionally summing positive/negative
/// values for stacked charts and forcing `0` into the range.
({double min, double max}) computeSeriesBounds(
  List<ChartSeries> series, {
  bool stacked = false,
  bool includeZero = false,
  List<ReferenceLine> referenceLines = const [],
}) {
  if (series.isEmpty) {
    return (min: 0, max: 10);
  }

  final maxLen = series.fold<int>(
    0,
    (prev, s) => math.max(prev, s.values.length),
  );
  if (maxLen == 0) {
    return (min: 0, max: 10);
  }

  var minVal = double.infinity;
  var maxVal = double.negativeInfinity;

  if (stacked) {
    for (var i = 0; i < maxLen; i++) {
      var posSum = 0.0;
      var negSum = 0.0;
      for (final s in series) {
        if (i >= s.values.length) continue;
        final v = s.values[i];
        if (!v.isFinite) continue;
        if (v >= 0) {
          posSum += v;
        } else {
          negSum += v;
        }
      }
      minVal = math.min(minVal, negSum);
      maxVal = math.max(maxVal, posSum);
    }
  } else {
    for (final s in series) {
      for (final v in s.values) {
        if (!v.isFinite) continue;
        minVal = math.min(minVal, v);
        maxVal = math.max(maxVal, v);
      }
    }
  }

  for (final ref in referenceLines) {
    if (!ref.value.isFinite) continue;
    minVal = math.min(minVal, ref.value);
    maxVal = math.max(maxVal, ref.value);
  }

  if (!minVal.isFinite || !maxVal.isFinite) {
    return (min: 0, max: 10);
  }

  if (includeZero) {
    minVal = math.min(minVal, 0);
    maxVal = math.max(maxVal, 0);
  }

  return (min: minVal, max: maxVal);
}

/// Returns the maximum number of data points across all [series].
int maxSeriesLength(List<ChartSeries> series) {
  var maxLen = 0;
  for (final s in series) {
    if (s.values.length > maxLen) {
      maxLen = s.values.length;
    }
  }
  return maxLen;
}
