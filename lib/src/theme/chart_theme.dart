import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'chart_palette.dart';

/// Complete visual styling tokens for charts in this package.
///
/// Can be supplied through [ChartProvider] or registered as a
/// `ThemeData.extensions` entry.
class ChartThemeData extends ThemeExtension<ChartThemeData> {
  /// Creates a chart theme.
  const ChartThemeData({
    required this.seriesColors,
    required this.gridColor,
    required this.axisLineColor,
    required this.crosshairColor,
    required this.labelTextStyle,
    required this.valueTextStyle,
    required this.tooltipBackground,
    required this.tooltipBorder,
    required this.tooltipTextStyle,
    required this.tooltipMutedTextStyle,
    this.tooltipRadius = 10.0,
    this.tooltipElevation = 6.0,
    this.backgroundColor = Colors.transparent,
    this.animationDuration = const Duration(milliseconds: 650),
    this.animationCurve = Curves.easeOutCubic,
    this.enableHaptics = true,
  });

  /// Builds a light theme from [palette].
  factory ChartThemeData.light({
    ChartPaletteName palette = ChartPaletteName.defaultPalette,
  }) {
    final colors = ChartPalette.of(palette).light;
    return ChartThemeData(
      seriesColors: colors,
      gridColor: const Color(0xFFE2E8F0),
      axisLineColor: const Color(0xFFCBD5E1),
      crosshairColor: const Color(0xFF64748B),
      labelTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: Color(0xFF64748B),
      ),
      valueTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFF0F172A),
      ),
      tooltipBackground: const Color(0xFFFFFFFF),
      tooltipBorder: const Color(0xFFE2E8F0),
      tooltipTextStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFF0F172A),
      ),
      tooltipMutedTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: Color(0xFF64748B),
      ),
    );
  }

  /// Builds a dark theme from [palette].
  factory ChartThemeData.dark({
    ChartPaletteName palette = ChartPaletteName.defaultPalette,
  }) {
    final colors = ChartPalette.of(palette).dark;
    return ChartThemeData(
      seriesColors: colors,
      gridColor: const Color(0xFF1E293B),
      axisLineColor: const Color(0xFF334155),
      crosshairColor: const Color(0xFF94A3B8),
      labelTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: Color(0xFF94A3B8),
      ),
      valueTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFFF1F5F9),
      ),
      tooltipBackground: const Color(0xFF0F172A),
      tooltipBorder: const Color(0xFF334155),
      tooltipTextStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Color(0xFFF8FAFC),
      ),
      tooltipMutedTextStyle: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: Color(0xFF94A3B8),
      ),
    );
  }

  /// Ordered palette used for series and slices without explicit colors.
  final List<Color> seriesColors;

  /// Color of horizontal/vertical gridlines.
  final Color gridColor;

  /// Color of baseline axis rules.
  final Color axisLineColor;

  /// Color of the scrub crosshair line.
  final Color crosshairColor;

  /// Text style for axis tick labels.
  final TextStyle labelTextStyle;

  /// Text style for inline value labels (e.g., on top of bars).
  final TextStyle valueTextStyle;

  /// Background surface color for floating tooltips.
  final Color tooltipBackground;

  /// Border stroke color for floating tooltips.
  final Color tooltipBorder;

  /// Primary text style inside floating tooltips.
  final TextStyle tooltipTextStyle;

  /// Secondary label text style inside floating tooltips.
  final TextStyle tooltipMutedTextStyle;

  /// Corner radius for tooltip containers.
  final double tooltipRadius;

  /// Shadow elevation for floating tooltips.
  final double tooltipElevation;

  /// Optional canvas fill color behind chart plots.
  final Color backgroundColor;

  /// Default entrance animation duration.
  final Duration animationDuration;

  /// Default entrance animation curve.
  final Curve animationCurve;

  /// Whether touch scrubbing emits selection haptic ticks on supported devices.
  final bool enableHaptics;

  /// Resolves a series/slice color by [index], honoring an optional [override].
  Color resolveColor(int index, {Color? override}) {
    if (override != null) return override;
    if (seriesColors.isEmpty) return const Color(0xFF2563EB);
    return seriesColors[index % seriesColors.length];
  }

  @override
  ChartThemeData copyWith({
    List<Color>? seriesColors,
    Color? gridColor,
    Color? axisLineColor,
    Color? crosshairColor,
    TextStyle? labelTextStyle,
    TextStyle? valueTextStyle,
    Color? tooltipBackground,
    Color? tooltipBorder,
    TextStyle? tooltipTextStyle,
    TextStyle? tooltipMutedTextStyle,
    double? tooltipRadius,
    double? tooltipElevation,
    Color? backgroundColor,
    Duration? animationDuration,
    Curve? animationCurve,
    bool? enableHaptics,
  }) {
    return ChartThemeData(
      seriesColors: seriesColors ?? this.seriesColors,
      gridColor: gridColor ?? this.gridColor,
      axisLineColor: axisLineColor ?? this.axisLineColor,
      crosshairColor: crosshairColor ?? this.crosshairColor,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
      valueTextStyle: valueTextStyle ?? this.valueTextStyle,
      tooltipBackground: tooltipBackground ?? this.tooltipBackground,
      tooltipBorder: tooltipBorder ?? this.tooltipBorder,
      tooltipTextStyle: tooltipTextStyle ?? this.tooltipTextStyle,
      tooltipMutedTextStyle:
          tooltipMutedTextStyle ?? this.tooltipMutedTextStyle,
      tooltipRadius: tooltipRadius ?? this.tooltipRadius,
      tooltipElevation: tooltipElevation ?? this.tooltipElevation,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      animationDuration: animationDuration ?? this.animationDuration,
      animationCurve: animationCurve ?? this.animationCurve,
      enableHaptics: enableHaptics ?? this.enableHaptics,
    );
  }

  @override
  ChartThemeData lerp(ThemeExtension<ChartThemeData>? other, double t) {
    if (other is! ChartThemeData) return this;
    final len = seriesColors.length;
    final otherLen = other.seriesColors.length;
    final count = len > otherLen ? len : otherLen;
    final lerpedColors = List<Color>.generate(count, (i) {
      final a = seriesColors[i % len];
      final b = other.seriesColors[i % otherLen];
      return Color.lerp(a, b, t) ?? a;
    });

    return ChartThemeData(
      seriesColors: lerpedColors,
      gridColor: Color.lerp(gridColor, other.gridColor, t) ?? gridColor,
      axisLineColor:
          Color.lerp(axisLineColor, other.axisLineColor, t) ?? axisLineColor,
      crosshairColor:
          Color.lerp(crosshairColor, other.crosshairColor, t) ?? crosshairColor,
      labelTextStyle: TextStyle.lerp(labelTextStyle, other.labelTextStyle, t) ??
          labelTextStyle,
      valueTextStyle: TextStyle.lerp(valueTextStyle, other.valueTextStyle, t) ??
          valueTextStyle,
      tooltipBackground:
          Color.lerp(tooltipBackground, other.tooltipBackground, t) ??
              tooltipBackground,
      tooltipBorder:
          Color.lerp(tooltipBorder, other.tooltipBorder, t) ?? tooltipBorder,
      tooltipTextStyle:
          TextStyle.lerp(tooltipTextStyle, other.tooltipTextStyle, t) ??
              tooltipTextStyle,
      tooltipMutedTextStyle: TextStyle.lerp(
            tooltipMutedTextStyle,
            other.tooltipMutedTextStyle,
            t,
          ) ??
          tooltipMutedTextStyle,
      tooltipRadius:
          lerpDouble(tooltipRadius, other.tooltipRadius, t) ?? tooltipRadius,
      tooltipElevation:
          lerpDouble(tooltipElevation, other.tooltipElevation, t) ??
              tooltipElevation,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t) ??
          backgroundColor,
      animationDuration: t < 0.5 ? animationDuration : other.animationDuration,
      animationCurve: t < 0.5 ? animationCurve : other.animationCurve,
      enableHaptics: t < 0.5 ? enableHaptics : other.enableHaptics,
    );
  }
}

/// Converts a fractional opacity (`0.0..1.0`) to an alpha-adjusted copy of
/// [color] without relying on Flutter 3.27+ `withValues` or deprecated
/// `withOpacity`.
Color applyOpacity(Color color, double opacity) {
  final alpha = (opacity.clamp(0.0, 1.0) * 255).round();
  return color.withAlpha(alpha);
}
