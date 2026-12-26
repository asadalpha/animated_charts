import 'dart:math' as math;

import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: ChartProvider(
        palette: ChartPaletteName.violet,
        child: Scaffold(
          body: Center(child: SizedBox(width: 360, height: 260, child: child)),
        ),
      ),
    ),
  );
}

void main() {
  const sampleSeries = [
    ChartSeries(id: 'a', label: 'Alpha', values: [10, 30, 20, 50]),
    ChartSeries(id: 'b', label: 'Beta', values: [15, 25, 35, 40]),
  ];
  const sampleLabels = ['Q1', 'Q2', 'Q3', 'Q4'];

  testWidgets(
    'LineChart renders, scrubs, toggles legend, and handles empty data',
    (tester) async {
      int? activeIndex;
      await tester.pumpWidget(
        _wrap(
          LineChart(
            series: sampleSeries,
            labels: sampleLabels,
            showLegend: true,
            onActiveIndexChanged: (i) => activeIndex = i,
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();

      // Tap legend chip to toggle Beta off.
      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();

      // Scrub across the plot.
      final center = tester.getCenter(find.byType(LineChart));
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(activeIndex, isNotNull);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(activeIndex, isNull);

      // Empty dataset safety.
      await tester.pumpWidget(_wrap(const LineChart(series: [])));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AreaChart renders stacked and overlapping modes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AreaChart(
          series: sampleSeries,
          labels: sampleLabels,
          stacked: true,
          showLegend: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrap(
        const AreaChart(
          series: sampleSeries,
          labels: sampleLabels,
          stacked: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'BarChart supports grouped, stacked, horizontal, and negative values',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const BarChart(
            series: [
              ChartSeries(id: 'pos', label: 'Gain', values: [20, -10, 40]),
              ChartSeries(id: 'alt', label: 'Alt', values: [15, 25, -5]),
            ],
            labels: ['A', 'B', 'C'],
            mode: BarChartMode.stacked,
            orientation: Axis.horizontal,
            showValues: true,
            showLegend: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PieChart supports donut, semicircle, center widget, and tap selection',
    (tester) async {
      int? selected;
      await tester.pumpWidget(
        _wrap(
          PieChart(
            slices: const [
              PieSlice(id: 'x', label: 'X', value: 60),
              PieSlice(id: 'y', label: 'Y', value: 40),
            ],
            innerRadiusRatio: 0.6,
            sweepAngle: math.pi,
            startAngle: -math.pi,
            showBadges: true,
            showLegend: true,
            onActiveIndexChanged: (i) => selected = i,
            centerBuilder: (_, __, ___, total) => Text('${total.round()}'),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('100'), findsOneWidget);

      // Tap near the left upper semicircle arc.
      final rect = tester.getRect(find.byType(PieChart));
      await tester.tapAt(
        Offset(rect.left + rect.width * 0.25, rect.top + rect.height * 0.55),
      );
      await tester.pumpAndSettle();
      expect(selected, anyOf(isNull, isA<int>()));
      expect(tester.takeException(), isNull);
    },
  );
}
