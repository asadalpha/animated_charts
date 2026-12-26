import 'package:flutter/material.dart';

import 'chart_palette.dart';
import 'chart_theme.dart';

/// Controls how [ChartProvider] picks between light and dark palettes.
enum ChartThemeMode {
  /// Follow the ambient `Theme.of(context).brightness`.
  system,

  /// Always render light chart tokens.
  light,

  /// Always render dark chart tokens.
  dark,
}

/// Provides global palette, light/dark mode, and interaction defaults to all
/// descendant chart widgets.
///
/// Mirrors the ergonomics of `<ChartProvider palette="violet" mode="system">`:
///
/// ```dart
/// ChartProvider(
///   palette: ChartPaletteName.violet,
///   mode: ChartThemeMode.system,
///   child: MyDashboard(),
/// )
/// ```
class ChartProvider extends InheritedWidget {
  /// Creates a chart theme provider.
  const ChartProvider({
    required super.child,
    this.palette = ChartPaletteName.defaultPalette,
    this.mode = ChartThemeMode.system,
    this.theme,
    super.key,
  });

  /// Built-in palette applied when [theme] is null.
  final ChartPaletteName palette;

  /// Light/dark mode resolution strategy.
  final ChartThemeMode mode;

  /// Optional explicit theme overriding [palette] and [mode].
  final ChartThemeData? theme;

  /// Resolves the effective [ChartThemeData] for [context].
  ///
  /// Resolution order:
  /// 1. Nearest [ChartProvider] ancestor
  /// 2. `Theme.of(context).extension<ChartThemeData>()`
  /// 3. Built-in `defaultPalette` matching ambient brightness
  static ChartThemeData of(BuildContext context) {
    final provider =
        context.dependOnInheritedWidgetOfExactType<ChartProvider>();
    final ambientBrightness = Theme.of(context).brightness;

    if (provider != null) {
      if (provider.theme != null) return provider.theme!;
      final effectiveBrightness = switch (provider.mode) {
        ChartThemeMode.system => ambientBrightness,
        ChartThemeMode.light => Brightness.light,
        ChartThemeMode.dark => Brightness.dark,
      };
      return effectiveBrightness == Brightness.dark
          ? ChartThemeData.dark(palette: provider.palette)
          : ChartThemeData.light(palette: provider.palette);
    }

    final ext = Theme.of(context).extension<ChartThemeData>();
    if (ext != null) return ext;

    return ambientBrightness == Brightness.dark
        ? ChartThemeData.dark()
        : ChartThemeData.light();
  }

  @override
  bool updateShouldNotify(ChartProvider oldWidget) {
    return oldWidget.palette != palette ||
        oldWidget.mode != mode ||
        oldWidget.theme != theme;
  }
}
