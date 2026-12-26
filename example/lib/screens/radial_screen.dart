import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class RadialScreen extends StatefulWidget {
  const RadialScreen({super.key});

  @override
  State<RadialScreen> createState() => _RadialScreenState();
}

class _RadialScreenState extends State<RadialScreen> {
  double _gaugeValue = 74;

  static const _radarCode = '''RadarChart(
  labels: const ['Speed', 'Power', 'UX', 'Scale', 'Security', 'Docs'],
  showLegend: true,
  series: const [
    ChartSeries(id: 'v1', label: 'v1.0', values: [70, 62, 78, 66, 80, 60]),
    ChartSeries(id: 'v2', label: 'v2.0', values: [92, 85, 95, 88, 90, 86], glow: true),
  ],
)''';

  static const _gaugeCode = '''GaugeChart(
  value: 74,
  label: 'Performance',
  segments: const [
    GaugeSegment(upTo: 0.4, color: Color(0xFFF43F5E)),
    GaugeSegment(upTo: 0.7, color: Color(0xFFF59E0B)),
    GaugeSegment(upTo: 1.0, color: Color(0xFF10B981)),
  ],
)''';

  static const _ringsCode = '''ProgressRingsChart(
  rings: const [
    ProgressRingData(label: 'Move', value: 0.86),
    ProgressRingData(label: 'Exercise', value: 0.72),
    ProgressRingData(label: 'Stand', value: 0.94),
  ],
)''';

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width - 32;
    final cardW = w >= 920 ? (w - 16) * 0.5 : w;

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
                title: 'RadarChart',
                subtitle: 'Multi-series spider comparison · Hover vertices',
                codeSnippet: _radarCode,
                height: 290,
                child: RadarChart(
                  labels: ['Speed', 'Power', 'UX', 'Scale', 'Security', 'Docs'],
                  showLegend: true,
                  series: [
                    ChartSeries(
                      id: 'v1',
                      label: 'v1.0',
                      values: [70, 62, 78, 66, 80, 60],
                    ),
                    ChartSeries(
                      id: 'v2',
                      label: 'v2.0',
                      values: [92, 85, 95, 88, 90, 86],
                      glow: true,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: cardW,
              child: GalleryCard(
                title: 'GaugeChart',
                subtitle: 'Segmented arc meter · Drag slider below',
                codeSnippet: _gaugeCode,
                height: 290,
                child: Column(
                  children: [
                    Expanded(
                      child: GaugeChart(
                        value: _gaugeValue,
                        label: 'Score',
                        valueFormatter: (v) => '${v.round()}%',
                        segments: const [
                          GaugeSegment(upTo: 0.4, color: Color(0xFFF43F5E)),
                          GaugeSegment(upTo: 0.7, color: Color(0xFFF59E0B)),
                          GaugeSegment(upTo: 1.0, color: Color(0xFF10B981)),
                        ],
                      ),
                    ),
                    Slider(
                      value: _gaugeValue,
                      min: 0,
                      max: 100,
                      onChanged: (v) => setState(() => _gaugeValue = v),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: cardW,
              child: GalleryCard(
                title: 'ProgressRingsChart',
                subtitle: 'Concentric animated goal rings',
                codeSnippet: _ringsCode,
                height: 260,
                child: ProgressRingsChart(
                  rings: const [
                    ProgressRingData(label: 'Move', value: 0.86),
                    ProgressRingData(label: 'Exercise', value: 0.72),
                    ProgressRingData(label: 'Stand', value: 0.94),
                  ],
                  centerBuilder: (context) => Text(
                    '84%',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
