import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';

/// Named built-in color palettes inspired by modern shadcn-style dashboards.
enum ChartPaletteName {
  /// Neutral slate & blue-indigo palette tuned for general analytics.
  defaultPalette,

  /// Violet and lavender hues with warm accent highlights.
  violet,

  /// Emerald and teal hues suited for finance and growth dashboards.
  emerald,

  /// Warm amber and coral tones for energy and operations metrics.
  amber,

  /// Rose and magenta hues for expressive consumer apps.
  rose,

  /// Crisp cyan and cobalt ocean tones.
  ocean,

  /// High-contrast multi-hue palette for dense multi-series comparisons.
  vivid,
}

/// Pair of light and dark series color lists for a single palette.
class ChartPalette {
  /// Creates a light/dark chart palette.
  const ChartPalette({required this.light, required this.dark});

  /// Series colors calibrated for light backgrounds.
  final List<Color> light;

  /// Series colors calibrated for dark backgrounds.
  final List<Color> dark;

  /// Returns the color list matching [brightness].
  List<Color> colorsFor(Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }

  /// Resolves a built-in palette by [name].
  static ChartPalette of(ChartPaletteName name) => switch (name) {
        ChartPaletteName.defaultPalette => _defaultPalette,
        ChartPaletteName.violet => _violetPalette,
        ChartPaletteName.emerald => _emeraldPalette,
        ChartPaletteName.amber => _amberPalette,
        ChartPaletteName.rose => _rosePalette,
        ChartPaletteName.ocean => _oceanPalette,
        ChartPaletteName.vivid => _vividPalette,
      };
}

const ChartPalette _defaultPalette = ChartPalette(
  light: [
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
  ],
  dark: [
    Color(0xFF60A5FA),
    Color(0xFF34D399),
    Color(0xFFFBBF24),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
    Color(0xFF22D3EE),
  ],
);

const ChartPalette _violetPalette = ChartPalette(
  light: [
    Color(0xFF7C3AED),
    Color(0xFFA855F7),
    Color(0xFF6366F1),
    Color(0xFFEC4899),
    Color(0xFF3B82F6),
    Color(0xFFC084FC),
  ],
  dark: [
    Color(0xFFA78BFA),
    Color(0xFFC084FC),
    Color(0xFF818CF8),
    Color(0xFFF472B6),
    Color(0xFF60A5FA),
    Color(0xFFD8B4FE),
  ],
);

const ChartPalette _emeraldPalette = ChartPalette(
  light: [
    Color(0xFF059669),
    Color(0xFF10B981),
    Color(0xFF0D9488),
    Color(0xFF84CC16),
    Color(0xFF0284C7),
    Color(0xFF34D399),
  ],
  dark: [
    Color(0xFF34D399),
    Color(0xFF6EE7B7),
    Color(0xFF2DD4BF),
    Color(0xFFA3E635),
    Color(0xFF38BDF8),
    Color(0xFF10B981),
  ],
);

const ChartPalette _amberPalette = ChartPalette(
  light: [
    Color(0xFFD97706),
    Color(0xFFEA580C),
    Color(0xFFF59E0B),
    Color(0xFFDC2626),
    Color(0xFFCA8A04),
    Color(0xFFFB923C),
  ],
  dark: [
    Color(0xFFFBBF24),
    Color(0xFFFB923C),
    Color(0xFFFCD34D),
    Color(0xFFF87171),
    Color(0xFFFACC15),
    Color(0xFFFDBA74),
  ],
);

const ChartPalette _rosePalette = ChartPalette(
  light: [
    Color(0xFFE11D48),
    Color(0xFFF43F5E),
    Color(0xFFDB2777),
    Color(0xFF9333EA),
    Color(0xFFFB7185),
    Color(0xFFEC4899),
  ],
  dark: [
    Color(0xFFFB7185),
    Color(0xFFFDA4AF),
    Color(0xFFF472B6),
    Color(0xFFC084FC),
    Color(0xFFF43F5E),
    Color(0xFFE879F9),
  ],
);

const ChartPalette _oceanPalette = ChartPalette(
  light: [
    Color(0xFF0284C7),
    Color(0xFF0891B2),
    Color(0xFF2563EB),
    Color(0xFF0D9488),
    Color(0xFF4F46E5),
    Color(0xFF06B6D4),
  ],
  dark: [
    Color(0xFF38BDF8),
    Color(0xFF22D3EE),
    Color(0xFF60A5FA),
    Color(0xFF2DD4BF),
    Color(0xFF818CF8),
    Color(0xFF67E8F9),
  ],
);

const ChartPalette _vividPalette = ChartPalette(
  light: [
    Color(0xFF2563EB),
    Color(0xFFE11D48),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
  ],
  dark: [
    Color(0xFF60A5FA),
    Color(0xFFFB7185),
    Color(0xFF34D399),
    Color(0xFFFBBF24),
    Color(0xFFA78BFA),
    Color(0xFF22D3EE),
  ],
);
