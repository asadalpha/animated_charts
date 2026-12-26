import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: ChartProvider(
      palette: ChartPaletteName.ocean,
      child: Scaffold(
        body: Center(child: SizedBox(width: 360, height: 280, child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('RadarChart renders multi-series and toggles legend', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const RadarChart(
          labels: ['A', 'B', 'C', 'D', 'E'],
          showLegend: true,
          series: [
            ChartSeries(id: 's1', label: 'One', values: [40, 60, 80, 50, 70]),
            ChartSeries(
              id: 's2',
              label: 'Two',
              values: [60, 75, 55, 90, 65],
              glow: true,
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('GaugeChart renders reading, segments, and updates cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const GaugeChart(
          value: 74,
          label: 'Score',
          segments: [
            GaugeSegment(upTo: 0.4, color: Color(0xFFF43F5E)),
            GaugeSegment(upTo: 1.0, color: Color(0xFF10B981)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('74'), findsOneWidget);
    expect(find.text('Score'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProgressRingsChart renders concentric rings and legend', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ProgressRingsChart(
          rings: [
            ProgressRingData(label: 'Move', value: 0.8),
            ProgressRingData(label: 'Focus', value: 0.6),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Move 80%'), findsOneWidget);
    expect(find.text('Focus 60%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HeatmapChart renders matrix and handles tap inspection', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const HeatmapChart(
          rowLabels: ['W1', 'W2'],
          columnLabels: ['Mon', 'Tue', 'Wed'],
          values: [
            [1, 4, 8],
            [2, 6, 9],
          ],
          showValues: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(HeatmapChart)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('FunnelChart renders conversion stages without error', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const FunnelChart(
          stages: [
            FunnelStage(label: 'Visits', value: 1000),
            FunnelStage(label: 'Trials', value: 400),
            FunnelStage(label: 'Paid', value: 120),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('CandlestickChart renders OHLC candles and scrubs', (
    tester,
  ) async {
    int? active;
    await tester.pumpWidget(
      _wrap(
        CandlestickChart(
          onActiveIndexChanged: (i) => active = i,
          candles: const [
            CandlePoint(label: 'M', open: 100, high: 112, low: 98, close: 108),
            CandlePoint(label: 'T', open: 108, high: 115, low: 102, close: 104),
            CandlePoint(label: 'W', open: 104, high: 120, low: 103, close: 118),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final center = tester.getCenter(find.byType(CandlestickChart));
    final g = await tester.startGesture(center);
    await g.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(active, isNotNull);
    await g.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScatterChart renders multi-series bubbles and legend', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const ScatterChart(
          showLegend: true,
          series: [
            ScatterSeries(
              id: 'a',
              label: 'Web',
              points: [
                ScatterPoint(x: 10, y: 20, radius: 6, label: 'P1'),
                ScatterPoint(x: 30, y: 45, radius: 10, label: 'P2'),
              ],
            ),
            ScatterSeries(
              id: 'b',
              label: 'App',
              points: [
                ScatterPoint(x: 20, y: 35, radius: 8, label: 'P3'),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
