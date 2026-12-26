import 'package:flutter/material.dart';

import '../theme/chart_provider.dart';
import '../theme/chart_theme.dart';

/// Entry displayed inside [ChartLegend].
@immutable
class ChartLegendItem {
  /// Creates a legend entry.
  const ChartLegendItem({
    required this.id,
    required this.label,
    required this.color,
    this.active = true,
  });

  /// Stable identifier passed to [ChartLegend.onToggle].
  final String id;

  /// Display text for the legend pill.
  final String label;

  /// Swatch dot color.
  final Color color;

  /// Whether the corresponding series is currently visible.
  final bool active;
}

/// Interactive pill/dot legend matching the active [ChartProvider] theme.
class ChartLegend extends StatelessWidget {
  /// Creates a chart legend.
  const ChartLegend({
    required this.items,
    this.onToggle,
    this.spacing = 8,
    this.runSpacing = 6,
    this.alignment = WrapAlignment.start,
    super.key,
  });

  /// Items rendered in the legend.
  final List<ChartLegendItem> items;

  /// Optional callback invoked when a user taps a legend item.
  final ValueChanged<String>? onToggle;

  /// Horizontal gap between items.
  final double spacing;

  /// Vertical gap between wrapped rows.
  final double runSpacing;

  /// Wrap alignment across the available width.
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      alignment: alignment,
      children: [
        for (final item in items)
          _LegendChip(
            item: item,
            theme: theme,
            onTap: onToggle == null ? null : () => onToggle!(item.id),
          ),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.item,
    required this.theme,
    required this.onTap,
  });

  final ChartLegendItem item;
  final ChartThemeData theme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final active = item.active;
    final content = AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: active ? 1.0 : 0.42,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: applyOpacity(item.color, active ? 0.10 : 0.04),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: applyOpacity(item.color, active ? 0.28 : 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: item.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              item.label,
              style: theme.labelTextStyle.copyWith(
                color: active ? theme.valueTextStyle.color : null,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                decoration: active ? null : TextDecoration.lineThrough,
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return content;
    return Semantics(
      button: true,
      toggled: active,
      label: item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: MouseRegion(cursor: SystemMouseCursors.click, child: content),
      ),
    );
  }
}
