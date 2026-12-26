import 'package:flutter/material.dart';

import '../theme/chart_provider.dart';
import '../theme/chart_theme.dart';

/// A single row displayed inside a default floating chart tooltip.
@immutable
class ChartTooltipEntry {
  /// Creates a tooltip entry.
  const ChartTooltipEntry({
    required this.label,
    required this.valueText,
    required this.color,
  });

  /// Series or slice label.
  final String label;

  /// Pre-formatted numeric value string.
  final String valueText;

  /// Swatch color associated with this row.
  final Color color;
}

/// Payload delivered to custom tooltip builders and scrub callbacks.
@immutable
class ChartTooltipData {
  /// Creates a tooltip payload.
  const ChartTooltipData({
    required this.index,
    required this.title,
    required this.entries,
    required this.anchor,
  });

  /// Active category or slice index.
  final int index;

  /// Header text (e.g., category label "Mar" or slice label).
  final String title;

  /// Series values at [index].
  final List<ChartTooltipEntry> entries;

  /// Anchor position in the chart widget's local coordinate space.
  final Offset anchor;
}

/// Signature for custom floating tooltip widgets.
typedef ChartTooltipBuilder = Widget Function(
  BuildContext context,
  ChartTooltipData data,
);

/// Default shadcn-style tooltip surface honoring [ChartProvider].
class ChartTooltipCard extends StatelessWidget {
  /// Creates a tooltip card for [data].
  const ChartTooltipCard({required this.data, super.key});

  /// Tooltip content to display.
  final ChartTooltipData data;

  @override
  Widget build(BuildContext context) {
    final theme = ChartProvider.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 112, maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.tooltipBackground,
        borderRadius: BorderRadius.circular(theme.tooltipRadius),
        border: Border.all(color: theme.tooltipBorder),
        boxShadow: [
          BoxShadow(
            color: applyOpacity(Colors.black, 0.12),
            blurRadius: theme.tooltipElevation * 2,
            offset: Offset(0, theme.tooltipElevation * 0.5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (data.title.isNotEmpty) ...[
            Text(
              data.title,
              style: theme.tooltipMutedTextStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
          ],
          for (var i = 0; i < data.entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: data.entries[i].color,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    data.entries[i].label,
                    style: theme.tooltipMutedTextStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                Text(data.entries[i].valueText, style: theme.tooltipTextStyle),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Positions a floating tooltip cleanly within [containerSize] so it never
/// clips past left, right, or top edges.
class FloatingChartTooltip extends StatelessWidget {
  /// Creates an edge-clamped floating tooltip overlay.
  const FloatingChartTooltip({
    required this.data,
    required this.containerSize,
    this.builder,
    super.key,
  });

  /// Active tooltip data.
  final ChartTooltipData data;

  /// Bounds of the enclosing chart widget.
  final Size containerSize;

  /// Optional custom tooltip widget builder.
  final ChartTooltipBuilder? builder;

  @override
  Widget build(BuildContext context) {
    // Estimate width/height conservatively for smooth edge clamping.
    const estimatedWidth = 156.0;
    const edgePadding = 8.0;
    final desiredLeft = data.anchor.dx - estimatedWidth * 0.5;
    final maxLeft = (containerSize.width - estimatedWidth - edgePadding).clamp(
      edgePadding,
      double.infinity,
    );
    final left = desiredLeft.clamp(edgePadding, maxLeft);

    final estimatedHeight = 36.0 + data.entries.length * 20.0;
    final showBelow = data.anchor.dy - estimatedHeight - 14 < 0;
    final top = showBelow
        ? (data.anchor.dy + 14).clamp(
            edgePadding,
            (containerSize.height - edgePadding).clamp(
              edgePadding,
              double.infinity,
            ),
          )
        : (data.anchor.dy - estimatedHeight - 14).clamp(
            edgePadding,
            double.infinity,
          );

    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        child: builder != null
            ? builder!(context, data)
            : ChartTooltipCard(data: data),
      ),
    );
  }
}
