import 'package:flutter/widgets.dart';

/// Animation configuration shared by all chart widgets.
@immutable
class ChartAnimationConfig {
  /// Creates an animation configuration.
  const ChartAnimationConfig({
    this.enabled = true,
    this.duration,
    this.curve,
    this.staggerFraction = 0.0,
  });

  /// Preset disabling entrance animations.
  static const ChartAnimationConfig none = ChartAnimationConfig(enabled: false);

  /// Whether entrance animations are enabled.
  final bool enabled;

  /// Optional override duration; falls back to `ChartThemeData.animationDuration`.
  final Duration? duration;

  /// Optional override curve; falls back to `ChartThemeData.animationCurve`.
  final Curve? curve;

  /// Stagger portion (`0.0..0.6`) used by bar/slice charts.
  final double staggerFraction;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ChartAnimationConfig &&
            other.enabled == enabled &&
            other.duration == duration &&
            other.curve == curve &&
            other.staggerFraction == staggerFraction;
  }

  @override
  int get hashCode => Object.hash(enabled, duration, curve, staggerFraction);
}

/// Computes the staggered progress (`0.0..1.0`) for item [index] of [count].
double staggeredProgress({
  required double progress,
  required int index,
  required int count,
  required double staggerFraction,
}) {
  if (count <= 1 || staggerFraction <= 0) {
    return progress.clamp(0.0, 1.0);
  }
  final clampedStagger = staggerFraction.clamp(0.0, 0.75);
  final itemSpan = 1.0 - clampedStagger;
  final start = (index / (count - 1)) * clampedStagger;
  return ((progress - start) / itemSpan).clamp(0.0, 1.0);
}

/// Returns `true` when animations should run for [config] in [context],
/// respecting platform reduced-motion settings.
bool shouldAnimateChart(BuildContext context, ChartAnimationConfig config) {
  if (!config.enabled) return false;
  return !MediaQuery.disableAnimationsOf(context);
}
