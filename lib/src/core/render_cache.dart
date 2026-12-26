import 'package:flutter/painting.dart';

/// Lightweight bounded cache for laid-out [TextPainter] instances so repeated
/// animation frames and scrub drags skip redundant text shaping.
class ChartTextPainterCache {
  final Map<Object, TextPainter> _entries = <Object, TextPainter>{};

  /// Maximum entries retained before clearing old layouts.
  static const int maxEntries = 160;

  /// Returns a laid-out [TextPainter] for [text] and [style].
  TextPainter obtain(
    String text,
    TextStyle style, {
    double maxWidth = double.infinity,
  }) {
    final key = Object.hash(text, style, maxWidth);
    final existing = _entries[key];
    if (existing != null) return existing;

    if (_entries.length >= maxEntries) {
      _entries.clear();
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: maxWidth);
    _entries[key] = painter;
    return painter;
  }

  /// Releases cached painters.
  void clear() => _entries.clear();
}

/// Shared default cache helper usable by cartesian and circular painters.
///
/// Using per-style keys prevents visual staleness across theme/palette updates.
final ChartTextPainterCache sharedChartTextCache = ChartTextPainterCache();
