import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class BarScreen extends StatefulWidget {
  const BarScreen({super.key});

  @override
  State<BarScreen> createState() => _BarScreenState();
}

class _BarScreenState extends State<BarScreen> {
  BarChartMode _mode = BarChartMode.grouped;
  Axis _orientation = Axis.vertical;
  bool _showValues = false;
  double _radius = 6;

  static const _labels = ['Q1', 'Q2', 'Q3', 'Q4'];
  static const _series = [
    ChartSeries(id: 'desktop', label: 'Desktop', values: [145, 190, 220, 260]),
    ChartSeries(id: 'mobile', label: 'Mobile', values: [95, 150, 185, 240]),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Grouped'),
              selected: _mode == BarChartMode.grouped,
              onSelected: (_) => setState(() => _mode = BarChartMode.grouped),
            ),
            ChoiceChip(
              label: const Text('Stacked'),
              selected: _mode == BarChartMode.stacked,
              onSelected: (_) => setState(() => _mode = BarChartMode.stacked),
            ),
            ChoiceChip(
              label: const Text('Vertical'),
              selected: _orientation == Axis.vertical,
              onSelected: (_) => setState(() => _orientation = Axis.vertical),
            ),
            ChoiceChip(
              label: const Text('Horizontal'),
              selected: _orientation == Axis.horizontal,
              onSelected: (_) => setState(() => _orientation = Axis.horizontal),
            ),
            FilterChip(
              label: const Text('Values'),
              selected: _showValues,
              onSelected: (v) => setState(() => _showValues = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('Corner radius: ${_radius.round()}px'),
            Expanded(
              child: Slider(
                value: _radius,
                min: 0,
                max: 18,
                onChanged: (v) => setState(() => _radius = v),
              ),
            ),
          ],
        ),
        GalleryCard(
          title: 'BarChart',
          subtitle: '${_mode.name} · ${_orientation.name}',
          height: 290,
          child: BarChart(
            series: _series,
            labels: _labels,
            mode: _mode,
            orientation: _orientation,
            barRadius: _radius,
            showValues: _showValues,
            showLegend: true,
            referenceLines: const [ReferenceLine(value: 200, label: 'Target')],
          ),
        ),
      ],
    );
  }
}
