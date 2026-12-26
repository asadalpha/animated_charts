import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';

import '../main.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key});

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'];

  static const _revenueSeries = [
    ChartSeries(
      id: 'mrr',
      label: 'MRR',
      values: [14200, 18900, 17400, 23600, 28100, 26500, 34200],
      glow: true,
    ),
    ChartSeries(
      id: 'target',
      label: 'Target',
      values: [15000, 17500, 20000, 22500, 25000, 27500, 30000],
      dashed: true,
      strokeWidth: 2,
    ),
  ];

  static const _trafficSeries = [
    ChartSeries(
      id: 'organic',
      label: 'Organic',
      values: [420, 510, 480, 620, 740, 690, 860],
    ),
    ChartSeries(
      id: 'paid',
      label: 'Paid',
      values: [180, 240, 210, 290, 340, 310, 390],
    ),
  ];

  static const _planSlices = [
    PieSlice(id: 'pro', label: 'Pro', value: 54),
    PieSlice(id: 'team', label: 'Team', value: 28),
    PieSlice(id: 'enterprise', label: 'Enterprise', value: 18),
  ];

  static const _mrrCode = '''LineChart(
  labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
  showLegend: true,
  referenceLines: const [
    ReferenceLine(
      value: 30000,
      label: 'Goal 30K',
      labelAlignment: ReferenceLineAlignment.left,
    ),
  ],
  series: const [
    ChartSeries(id: 'mrr', label: 'MRR', values: [14200, 18900, 17400, 23600, 28100, 26500, 34200], glow: true),
    ChartSeries(id: 'target', label: 'Target', values: [15000, 17500, 20000, 22500, 25000, 27500, 30000], dashed: true),
  ],
)''';

  static const _areaCode = '''AreaChart(
  labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
  stacked: true,
  showLegend: true,
  series: const [
    ChartSeries(id: 'organic', label: 'Organic', values: [420, 510, 480, 620, 740, 690, 860]),
    ChartSeries(id: 'paid', label: 'Paid', values: [180, 240, 210, 290, 340, 310, 390]),
  ],
)''';

  static const _barCode = '''BarChart(
  labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
  showLegend: true,
  referenceLines: const [
    ReferenceLine(
      value: 600,
      label: 'Avg 600',
      labelAlignment: ReferenceLineAlignment.left,
    ),
  ],
  series: const [
    ChartSeries(id: 'organic', label: 'Organic', values: [420, 510, 480, 620, 740, 690, 860]),
    ChartSeries(id: 'paid', label: 'Paid', values: [180, 240, 210, 290, 340, 310, 390]),
  ],
)''';

  static const _pieCode = '''PieChart.donut(
  slices: const [
    PieSlice(id: 'pro', label: 'Pro', value: 54),
    PieSlice(id: 'team', label: 'Team', value: 28),
    PieSlice(id: 'enterprise', label: 'Enterprise', value: 18),
  ],
  showLegend: true,
  centerBuilder: (context, idx, active, total) => Text(active?.label ?? r'\$128K'),
)''';

  @override
  Widget build(BuildContext context) {
    final kpiWidth = _kpiWidth(context);
    final cardWidth = _cardWidth(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: kpiWidth,
              child: const ChartCard(
                title: 'Active Users',
                kpiValue: '18.4K',
                delta: '+14.2%',
                deltaPositive: true,
                height: 44,
                child: SparklineChart(
                  values: [12, 14, 13, 16, 15, 19, 22, 24],
                  autoTrendColor: true,
                  glow: true,
                ),
              ),
            ),
            SizedBox(
              width: kpiWidth,
              child: const ChartCard(
                title: 'Conversion Rate',
                kpiValue: '4.68%',
                delta: '+0.8%',
                deltaPositive: true,
                height: 44,
                child: SparklineChart(
                  values: [3.2, 3.6, 3.4, 3.9, 4.1, 4.0, 4.4, 4.68],
                  autoTrendColor: true,
                ),
              ),
            ),
            SizedBox(
              width: kpiWidth,
              child: const ChartCard(
                title: 'Churn Rate',
                kpiValue: '1.92%',
                delta: '-0.3%',
                deltaPositive: false,
                height: 44,
                child: SparklineChart(
                  values: [2.8, 2.6, 2.5, 2.3, 2.4, 2.1, 2.0, 1.92],
                  autoTrendColor: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            SizedBox(
              width: cardWidth,
              child: const GalleryCard(
                title: 'Monthly Recurring Revenue',
                subtitle: 'Hover or scrub to inspect points',
                codeSnippet: _mrrCode,
                height: 240,
                child: LineChart(
                  series: _revenueSeries,
                  labels: _months,
                  showLegend: true,
                  referenceLines: [
                    ReferenceLine(
                      value: 30000,
                      label: 'Goal 30K',
                      labelAlignment: ReferenceLineAlignment.left,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: const GalleryCard(
                title: 'Acquisition Channels',
                subtitle: 'Stacked organic & paid growth',
                codeSnippet: _areaCode,
                height: 240,
                child: AreaChart(
                  series: _trafficSeries,
                  labels: _months,
                  stacked: true,
                  showLegend: true,
                ),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: const GalleryCard(
                title: 'Weekly Signups',
                subtitle: 'Grouped comparison with threshold',
                codeSnippet: _barCode,
                height: 240,
                child: BarChart(
                  series: _trafficSeries,
                  labels: _months,
                  showLegend: true,
                  referenceLines: [
                    ReferenceLine(
                      value: 600,
                      label: 'Avg 600',
                      labelAlignment: ReferenceLineAlignment.left,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: GalleryCard(
                title: 'Revenue Mix',
                subtitle: 'Tap slices to focus & inspect',
                codeSnippet: _pieCode,
                height: 240,
                child: PieChart.donut(
                  slices: _planSlices,
                  showLegend: true,
                  centerBuilder: (context, idx, active, total) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          active != null
                              ? '${((active.value / total) * 100).round()}%'
                              : '\$128K',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          active?.label ?? 'Total ARR',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  double _kpiWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width - 32;
    if (w >= 860) return (w - 32) / 3;
    return w;
  }

  double _cardWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width - 32;
    if (w >= 960) return (w - 16) * 0.5;
    return w;
  }
}
