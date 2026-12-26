# Developer Guides — `animated_charts`

## 1. Custom Color Palettes

Use `ChartThemeData.light()` / `.dark()` with `.copyWith(...)` to align charts with your brand tokens:

```dart
final brandTheme = ChartThemeData.dark().copyWith(
  seriesColors: const [
    Color(0xFF38BDF8), // cyan
    Color(0xFFA78BFA), // violet
    Color(0xFF34D399), // emerald
    Color(0xFFFBBF24), // amber
  ],
  gridColor: const Color(0xFF1F2937),
  tooltipBackground: const Color(0xFF111827),
  tooltipBorder: const Color(0xFF374151),
  tooltipRadius: 12,
  enableHaptics: true,
);

ChartProvider(
  theme: brandTheme,
  child: MyScreen(),
);
```

Per-series overrides always take precedence over the active palette:

```dart
const ChartSeries(
  id: 'revenue',
  label: 'Revenue',
  color: Color(0xFF10B981),
  values: [10, 22, 18, 35],
)
```

---

## 2. Custom Number Formatting

Pass `valueFormatter` to control tooltip text (and `ChartAxisConfig(labelFormatter: ...)` for axis ticks):

```dart
String currency(double v) => '\$${formatCompactNumber(v)}';

LineChart.single(
  values: const [12000, 18400, 24500, 31200],
  labels: const ['Q1', 'Q2', 'Q3', 'Q4'],
  yAxis: ChartAxisConfig(labelFormatter: currency),
  valueFormatter: (v) => '\$${v.toStringAsFixed(0)}',
)
```

---

## 3. Keeping High-Frequency Dashboards Fast

1. **Keep `ChartSeries` instances `const` or memoized** — all models implement value equality (`==` and `hashCode`), so unchanged lists skip re-triggering entrance animations.
2. **Use `SparklineChart` inside `ListView` / `DataTable` rows** — it skips axis layout, tick calculation, and tooltip overlays.
3. **Disable animations for live ticking feeds** with `animation: ChartAnimationConfig.none` when pushing updates every few hundred milliseconds.
4. **Clear the shared text cache** if your app dynamically rotates hundreds of unique locales/font styles (`sharedChartTextCache.clear()`).

---

## 4. Building Your Own Chart Using Core Primitives

All math helpers are exported directly from `package:animated_charts/animated_charts.dart` with zero widget coupling:

```dart
final bounds = computeSeriesBounds(mySeries, includeZero: true);
final nice = computeNiceTicks(bounds.min, bounds.max, targetCount: 5);
final yScale = LinearScale(
  domainMin: nice.min,
  domainMax: nice.max,
  rangeMin: plotRect.bottom,
  rangeMax: plotRect.top,
);
final xBands = BandScale(
  count: labels.length,
  rangeMin: plotRect.left,
  rangeMax: plotRect.right,
);
final path = buildCurvePath(points, ChartCurve.smooth);
drawDashedLine(canvas, start, end, gridPaint);
```

This makes adding custom charts (e.g., spark bars, range bands, bullet charts) straightforward while preserving visual consistency with the rest of the kit.
