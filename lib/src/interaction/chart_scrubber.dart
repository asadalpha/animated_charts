import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Wraps a chart canvas with unified tap, drag-scrub, and desktop hover
/// callbacks.
class ChartScrubber extends StatelessWidget {
  /// Creates a pointer scrubber wrapper.
  const ChartScrubber({
    required this.child,
    required this.enabled,
    required this.onPositionChanged,
    required this.onScrubEnd,
    this.axis = Axis.horizontal,
    super.key,
  });

  /// Chart canvas child widget.
  final Widget child;

  /// When `false`, gestures pass straight through untouched.
  final bool enabled;

  /// Called with the pointer's local position while tapping, dragging, or hovering.
  final ValueChanged<Offset> onPositionChanged;

  /// Called when the pointer leaves or ends scrubbing.
  final VoidCallback onScrubEnd;

  /// Primary drag axis (so vertical page scrolling stays natural for vertical charts).
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    return MouseRegion(
      onHover: (PointerHoverEvent e) => onPositionChanged(e.localPosition),
      onExit: (_) => onScrubEnd(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => onPositionChanged(d.localPosition),
        onTapUp: (_) => onScrubEnd(),
        onTapCancel: onScrubEnd,
        onHorizontalDragStart: axis == Axis.horizontal
            ? (d) => onPositionChanged(d.localPosition)
            : null,
        onHorizontalDragUpdate: axis == Axis.horizontal
            ? (d) => onPositionChanged(d.localPosition)
            : null,
        onHorizontalDragEnd:
            axis == Axis.horizontal ? (_) => onScrubEnd() : null,
        onHorizontalDragCancel: axis == Axis.horizontal ? onScrubEnd : null,
        onVerticalDragStart: axis == Axis.vertical
            ? (d) => onPositionChanged(d.localPosition)
            : null,
        onVerticalDragUpdate: axis == Axis.vertical
            ? (d) => onPositionChanged(d.localPosition)
            : null,
        onVerticalDragEnd: axis == Axis.vertical ? (_) => onScrubEnd() : null,
        onVerticalDragCancel: axis == Axis.vertical ? onScrubEnd : null,
        child: child,
      ),
    );
  }
}
