import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: ChartProvider(
      palette: ChartPaletteName.emerald,
      child: Scaffold(
        body: Center(child: SizedBox(width: 360, height: 320, child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('Single-series convenience factories render without error', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        Column(
          children: [
            Expanded(
              child: LineChart.single(
                values: const [10, 22, 18, 35],
                labels: const ['A', 'B', 'C', 'D'],
                glow: true,
                referenceLines: const [
                  ReferenceLine(
                    value: 25,
                    label: 'Goal',
                    labelAlignment: ReferenceLineAlignment.left,
                  ),
                ],
              ),
            ),
            Expanded(
              child: AreaChart.single(
                values: const [5, 14, 12, 26],
                labels: const ['A', 'B', 'C', 'D'],
              ),
            ),
            Expanded(
              child: BarChart.single(
                values: const [12, 24, 18, 30],
                labels: const ['A', 'B', 'C', 'D'],
                showValues: true,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('PieChart.donut and PieChart.semicircle factories render cleanly',
      (tester) async {
    await tester.pumpWidget(
      _wrap(
        Row(
          children: [
            Expanded(
              child: PieChart.donut(
                slices: const [
                  PieSlice(id: 'a', label: 'A', value: 60),
                  PieSlice(id: 'b', label: 'B', value: 40),
                ],
              ),
            ),
            Expanded(
              child: PieChart.semicircle(
                slices: const [
                  PieSlice(id: 'used', label: 'Used', value: 75),
                  PieSlice(id: 'free', label: 'Free', value: 25),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChartCard and SparklineChart render KPI, delta, and trend line',
      (tester) async {
    int? scrubbed;
    await tester.pumpWidget(
      _wrap(
        ChartCard(
          title: 'Active Users',
          subtitle: 'Last 7 days',
          kpiValue: '18.4K',
          delta: '+14.2%',
          deltaPositive: true,
          height: 44,
          child: SparklineChart(
            values: const [10, 14, 13, 18, 22, 25],
            autoTrendColor: true,
            glow: true,
            onActiveIndexChanged: (i) => scrubbed = i,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Active Users'), findsOneWidget);
    expect(find.text('18.4K'), findsOneWidget);
    expect(find.text('+14.2%'), findsOneWidget);

    final center = tester.getCenter(find.byType(SparklineChart));
    final g = await tester.startGesture(center);
    await g.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(scrubbed, isNotNull);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test('ChartTextPainterCache reuses laid-out painters for identical keys', () {
    final cache = ChartTextPainterCache();
    const style = TextStyle(fontSize: 12);
    final p1 = cache.obtain('1.5K', style);
    final p2 = cache.obtain('1.5K', style);
    expect(identical(p1, p2), isTrue);

    cache.clear();
    final p3 = cache.obtain('1.5K', style);
    expect(identical(p1, p3), isFalse);
  });
}
