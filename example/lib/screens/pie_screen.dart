import 'dart:math' as math;

import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class PieScreen extends StatefulWidget {
  const PieScreen({super.key});

  @override
  State<PieScreen> createState() => _PieScreenState();
}

class _PieScreenState extends State<PieScreen> {
  double _innerRatio = 0.6;
  double _padAngle = 0.03;
  bool _semicircle = false;
  bool _showBadges = true;

  static const _slices = [
    PieSlice(id: 'direct', label: 'Direct', value: 42),
    PieSlice(id: 'social', label: 'Social', value: 26),
    PieSlice(id: 'referral', label: 'Referral', value: 19),
    PieSlice(id: 'email', label: 'Email', value: 13),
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
            FilterChip(
              label: const Text('Semicircle'),
              selected: _semicircle,
              onSelected: (v) => setState(() => _semicircle = v),
            ),
            FilterChip(
              label: const Text('Badges'),
              selected: _showBadges,
              onSelected: (v) => setState(() => _showBadges = v),
            ),
          ],
        ),
        Row(
          children: [
            Text('Hole: ${(_innerRatio * 100).round()}%'),
            Expanded(
              child: Slider(
                value: _innerRatio,
                min: 0,
                max: 0.82,
                onChanged: (v) => setState(() => _innerRatio = v),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Text('Gap: ${(_padAngle * 100).toStringAsFixed(1)}'),
            Expanded(
              child: Slider(
                value: _padAngle,
                min: 0,
                max: 0.12,
                onChanged: (v) => setState(() => _padAngle = v),
              ),
            ),
          ],
        ),
        GalleryCard(
          title: _semicircle ? 'Semicircle Donut' : 'Pie / Donut Chart',
          subtitle: 'Tap or hover slices to focus',
          height: 300,
          child: PieChart(
            slices: _slices,
            innerRadiusRatio: _innerRatio,
            padAngle: _padAngle,
            startAngle: _semicircle ? -math.pi : -math.pi / 2,
            sweepAngle: _semicircle ? math.pi : math.pi * 2,
            showBadges: _showBadges,
            showLegend: true,
            centerBuilder: (context, idx, active, total) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    active != null
                        ? '${((active.value / total) * 100).round()}%'
                        : '${total.round()}',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    active?.label ?? 'Total',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
