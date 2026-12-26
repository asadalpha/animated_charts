import 'package:flutter/material.dart';

import '../theme/chart_provider.dart';
import '../theme/chart_theme.dart';

/// Optional shadcn-style card wrapper for composing KPI and dashboard charts
/// in a few lines of code.
///
/// Automatically matches the active [ChartProvider] light/dark styling.
///
/// ```dart
/// ChartCard(
///   title: 'Monthly Revenue',
///   subtitle: 'Last 7 months',
///   kpiValue: r'$34.2K',
///   delta: '+18.4%',
///   deltaPositive: true,
///   height: 220,
///   child: LineChart.single(
///     values: const [14200, 18900, 17400, 23600, 28100, 26500, 34200],
///     labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
///   ),
/// )
/// ```
class ChartCard extends StatelessWidget {
  /// Creates a dashboard chart card.
  const ChartCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.kpiValue,
    this.delta,
    this.deltaPositive = true,
    this.trailing,
    this.footer,
    this.height = 240,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 16,
    this.backgroundColor,
    this.borderColor,
    super.key,
  });

  /// Primary card title.
  final String title;

  /// Optional secondary descriptor below [title].
  final String? subtitle;

  /// Optional headline KPI value (e.g. `"\$34.2K"`).
  final String? kpiValue;

  /// Optional delta pill text (e.g. `"+18.4%"` or `"-2.1%"`).
  final String? delta;

  /// Colors [delta] emerald when `true`, rose when `false`.
  final bool deltaPositive;

  /// Optional trailing action widget (e.g. timeframe dropdown or code button).
  final Widget? trailing;

  /// Optional widget rendered below the chart (e.g. notes or links).
  final Widget? footer;

  /// Chart content rendered inside a fixed-height box of [height].
  final Widget child;

  /// Height allocated to [child].
  final double height;

  /// Inner card padding.
  final EdgeInsetsGeometry padding;

  /// Outer corner radius.
  final double borderRadius;

  /// Optional explicit surface color override.
  final Color? backgroundColor;

  /// Optional explicit border color override.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final chartTheme = ChartProvider.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface =
        backgroundColor ?? (isDark ? const Color(0xFF0F172A) : Colors.white);
    final border = borderColor ?? chartTheme.tooltipBorder;
    final deltaColor =
        deltaPositive ? const Color(0xFF10B981) : const Color(0xFFF43F5E);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: chartTheme.valueTextStyle.color,
                          ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: chartTheme.labelTextStyle.color,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
          if (kpiValue != null || delta != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (kpiValue != null)
                  Text(
                    kpiValue!,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: chartTheme.valueTextStyle.color,
                        ),
                  ),
                if (kpiValue != null && delta != null) const SizedBox(width: 8),
                if (delta != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: applyOpacity(deltaColor, 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      delta!,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: deltaColor,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(height: height, child: child),
          if (footer != null) ...[
            const SizedBox(height: 12),
            footer!,
          ],
        ],
      ),
    );
  }
}
