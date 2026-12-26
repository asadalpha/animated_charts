import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class MoreChartsScreen extends StatelessWidget {
  const MoreChartsScreen({super.key});

  static const _heatmapData = [
    [1.0, 3.0, 6.0, 4.0, 8.0, 2.0, 5.0],
    [4.0, 7.0, 9.0, 5.0, 6.0, 3.0, 1.0],
    [2.0, 5.0, 8.0, 10.0, 7.0, 4.0, 3.0],
    [0.0, 2.0, 4.0, 6.0, 9.0, 5.0, 2.0],
  ];

  static const _candles = [
    CandlePoint(label: 'Mon', open: 142, high: 151, low: 139, close: 149),
    CandlePoint(label: 'Tue', open: 149, high: 155, low: 144, close: 146),
    CandlePoint(label: 'Wed', open: 146, high: 158, low: 145, close: 156),
    CandlePoint(label: 'Thu', open: 156, high: 162, low: 150, close: 152),
    CandlePoint(label: 'Fri', open: 152, high: 166, low: 151, close: 164),
    CandlePoint(label: 'Sat', open: 164, high: 171, low: 160, close: 169),
    CandlePoint(label: 'Sun', open: 169, high: 173, low: 162, close: 165),
  ];

  static const _funnelStages = [
    FunnelStage(label: 'Visitors', value: 12400),
    FunnelStage(label: 'Signups', value: 5800),
    FunnelStage(label: 'Activated', value: 3200),
    FunnelStage(label: 'Trial', value: 1650),
    FunnelStage(label: 'Paid', value: 890),
  ];

  static const _scatterSeries = [
    ScatterSeries(
      id: 'web',
      label: 'Web',
      points: [
        ScatterPoint(x: 10, y: 24, radius: 7, label: 'Campaign A'),
        ScatterPoint(x: 24, y: 42, radius: 10, label: 'Campaign B'),
        ScatterPoint(x: 38, y: 36, radius: 8, label: 'Campaign C'),
        ScatterPoint(x: 56, y: 68, radius: 12, label: 'Campaign D'),
        ScatterPoint(x: 74, y: 61, radius: 9, label: 'Campaign E'),
      ],
    ),
    ScatterSeries(
      id: 'mobile',
      label: 'Mobile',
      points: [
        ScatterPoint(x: 18, y: 52, radius: 9, label: 'App A'),
        ScatterPoint(x: 34, y: 60, radius: 11, label: 'App B'),
        ScatterPoint(x: 52, y: 45, radius: 7, label: 'App C'),
        ScatterPoint(x: 68, y: 82, radius: 13, label: 'App D'),
      ],
    ),
  ];

  static const _heatmapCode = '''HeatmapChart(
  rowLabels: const ['W1', 'W2', 'W3', 'W4'],
  columnLabels: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  values: const [
    [1, 3, 6, 4, 8, 2, 5],
    [4, 7, 9, 5, 6, 3, 1],
  ],
)''';

  static const _funnelCode = '''FunnelChart(
  stages: const [
    FunnelStage(label: 'Visitors', value: 12400),
    FunnelStage(label: 'Signups', value: 5800),
    FunnelStage(label: 'Paid', value: 890),
  ],
)''';

  static const _candleCode = '''CandlestickChart(
  candles: const [
    CandlePoint(label: 'Mon', open: 142, high: 151, low: 139, close: 149),
    CandlePoint(label: 'Tue', open: 149, high: 155, low: 144, close: 146),
  ],
)''';

  static const _scatterCode = '''ScatterChart(
  showLegend: true,
  series: const [
    ScatterSeries(
      id: 'web',
      label: 'Web',
      points: [ScatterPoint(x: 10, y: 24, radius: 8, label: 'A')],
    ),
  ],
)''';

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width - 32;
    final cardW = w >= 960 ? (w - 16) * 0.5 : w;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: cardW,
              child: const GalleryCard(
                title: 'HeatmapChart',
                subtitle: 'Activity matrix with auto palette intensity ramp',
                codeSnippet: _heatmapCode,
                height: 240,
                child: HeatmapChart(
                  rowLabels: ['W1', 'W2', 'W3', 'W4'],
                  columnLabels: [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ],
                  values: _heatmapData,
                ),
              ),
            ),
            SizedBox(
              width: cardW,
              child: const GalleryCard(
                title: 'FunnelChart',
                subtitle: 'Conversion stages & automatic drop-off %',
                codeSnippet: _funnelCode,
                height: 240,
                child: FunnelChart(stages: _funnelStages),
              ),
            ),
            SizedBox(
              width: cardW,
              child: const GalleryCard(
                title: 'CandlestickChart',
                subtitle: 'OHLC price chart · Scrub for O/H/L/C tooltip',
                codeSnippet: _candleCode,
                height: 250,
                child: CandlestickChart(candles: _candles),
              ),
            ),
            SizedBox(
              width: cardW,
              child: const GalleryCard(
                title: 'ScatterChart',
                subtitle: 'Multi-series bubble plot · Hover points',
                codeSnippet: _scatterCode,
                height: 250,
                child: ScatterChart(
                  series: _scatterSeries,
                  showLegend: true,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
