import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// Tracks the last active scrub index so selection haptic ticks only fire
/// when crossing into a new data point.
class ChartHapticController {
  int? _lastIndex;

  /// Emits a subtle selection tick when [index] differs from the previous index
  /// and [enabled] is true (skipped on web to avoid `navigator.vibrate`
  /// browser console warnings during hover).
  void notifyIndexChanged(int? index, {required bool enabled}) {
    if (index == _lastIndex) return;
    _lastIndex = index;
    if (enabled && !kIsWeb && index != null) {
      HapticFeedback.selectionClick();
    }
  }

  /// Resets the tracked index (e.g., when scrubbing ends).
  void reset() {
    _lastIndex = null;
  }
}
