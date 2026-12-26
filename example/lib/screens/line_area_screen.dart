import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class LineAreaScreen extends StatefulWidget {
  const LineAreaScreen({super.key});

  @override
  State<LineAreaScreen> createState() => _LineAreaScreenState();
}

class _LineAreaScreenState extends State<LineAreaScreen> {
  ChartCurve _curve = ChartCurve.smooth;
  bool _glow = true;
  bool _showDots = false;
  bool _stacked = true;

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final lineSeries = [
      ChartSeries(
        id: 'ios',
        label: 'iOS',
        values: const [320, 460, 410, 580, 710, 650, 840],
        glow: _glow,
        showDots: _showDots,
      ),
      ChartSeries(
        id: 'android',
        label: 'Android',
        values: const [240, 310, 380, 430, 510, 590, 640],
        glow: _glow,
        showDots: _showDots,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final c in [
              ChartCurve.smooth,
              ChartCurve.linear,
              ChartCurve.step,
            ])
              ChoiceChip(
                label: Text(c.name),
                selected: _curve == c,
                onSelected: (_) => setState(() => _curve = c),
              ),
            FilterChip(
              label: const Text('Glow'),
              selected: _glow,
              onSelected: (v) => setState(() => _glow = v),
            ),
            FilterChip(
              label: const Text('Dots'),
              selected: _showDots,
              onSelected: (v) => setState(() => _showDots = v),
            ),
            FilterChip(
              label: const Text('Stacked Area'),
              selected: _stacked,
              onSelected: (v) => setState(() => _stacked = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GalleryCard(
          title: 'LineChart',
          subtitle: 'Curve: ${_curve.name} · Drag horizontally to scrub',
          height: 260,
          child: LineChart(
            series: lineSeries,
            labels: _labels,
            curve: _curve,
            showLegend: true,
          ),
        ),
        const SizedBox(height: 16),
        GalleryCard(
          title: 'AreaChart',
          subtitle: _stacked ? 'Stacked gradient bands' : 'Overlapping areas',
          height: 260,
          child: AreaChart(
            series: lineSeries,
            labels: _labels,
            curve: _curve,
            stacked: _stacked,
            showLegend: true,
          ),
        ),
      ],
    );
  }
}
