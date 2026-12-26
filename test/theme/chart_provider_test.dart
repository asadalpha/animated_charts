import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ChartProvider resolves palette and mode overrides', (
    tester,
  ) async {
    late ChartThemeData captured;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: ChartProvider(
          palette: ChartPaletteName.emerald,
          mode: ChartThemeMode.dark,
          child: Builder(
            builder: (context) {
              captured = ChartProvider.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(
      captured.seriesColors,
      ChartPalette.of(ChartPaletteName.emerald).dark,
    );
    expect(captured.tooltipBackground, const Color(0xFF0F172A));
  });

  testWidgets('ChartProvider falls back to ThemeExtension when absent', (
    tester,
  ) async {
    late ChartThemeData captured;
    final custom = ChartThemeData.light(palette: ChartPaletteName.rose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light().copyWith(extensions: [custom]),
        home: Builder(
          builder: (context) {
            captured = ChartProvider.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(captured.seriesColors, custom.seriesColors);
  });
}
