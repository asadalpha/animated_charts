## 0.1.0

* Initial release of `animated_charts`.
* Pure-Dart core math engine: `LinearScale`, `BandScale`, Heckbert `computeNiceTicks`, Fritsch–Carlson monotone cubic / linear / step curve builders, `drawDashedLine`, `ChartTextPainterCache`, and `formatCompactNumber`.
* Unified theming with `ChartProvider`, `ChartThemeData` (`ThemeExtension`), and 7 built-in light/dark palettes (`defaultPalette`, `violet`, `emerald`, `amber`, `rose`, `ocean`, `vivid`).
* Shared animation & interaction layer: reduced-motion awareness, pointer scrubber with desktop hover, edge-clamped floating tooltips, interactive series legends, and throttled selection haptics.
* Charts & helpers: `LineChart` (+ `.single`), `AreaChart` (+ `.single`, overlapping & stacked), `BarChart` (+ `.single`, grouped/stacked, vertical/horizontal), `PieChart` (+ `.donut`, `.semicircle`), `SparklineChart`, and `ChartCard`.
* Pill-styled `ReferenceLine` badges (`left` / `right` alignment) rendered cleanly above strokes and glows.
* Interactive `example/` gallery app with KPI sparklines, palette switcher, dark-mode toggle, and copyable Dart code snippets.
