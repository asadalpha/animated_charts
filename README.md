# animated_charts

Cohesive, animated, **zero-dependency** Flutter chart kit inspired by modern
shadcn-style dashboards and `expo-charts`.

- **Zero external dependencies** — pure Dart + `CustomPainter` directly on Impeller/Skia. Runs on iOS, Android, Web, Windows, macOS, and Linux.
- **Fast & optimized** — zero-allocation `drawDashedLine` for grids/crosshairs, bounded `ChartTextPainterCache` for tick/value shaping, clip-rect reveal animations (no per-frame `PathMetrics` overhead), and `RepaintBoundary` isolation.
- **Unified theming** — wrap any subtree in `ChartProvider` (or register `ChartThemeData` as a `ThemeExtension`) with 7 tuned light/dark palettes.
- **Easy DX** — one-line factory constructors (`LineChart.single`, `AreaChart.single`, `BarChart.single`, `PieChart.donut`, `PieChart.semicircle`), `SparklineChart`, and `ChartCard`.
- **Tactile & accessible** — drag/tap scrubbing, desktop hover, edge-clamped tooltips, interactive legends, throttled selection haptics, `Semantics` labels, and automatic reduced-motion support.

---

## Installation

Add `animated_charts` to your `pubspec.yaml`:

```yaml
dependencies:
  animated_charts: ^0.1.0
```

Then import the single barrel library:

```dart
import 'package:animated_charts/animated_charts.dart';
```

---

## 30-Second Quick Start

Wrap your app (or dashboard section) with `ChartProvider`, then drop in any chart widget:

```dart
ChartProvider(
  palette: ChartPaletteName.violet,
  mode: ChartThemeMode.system, // system | light | dark
  child: ChartCard(
    title: 'Monthly Revenue',
    subtitle: 'Last 7 months',
    kpiValue: r'$34.2K',
    delta: '+18.4%',
    height: 220,
    child: LineChart.single(
      values: const [14200, 18900, 17400, 23600, 28100, 26500, 34200],
      labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
      glow: true,
      referenceLines: const [
        ReferenceLine(
          value: 30000,
          label: 'Goal 30K',
          labelAlignment: ReferenceLineAlignment.left,
        ),
      ],
    ),
  ),
);
```

---

## Widget Cheat Sheet

| Widget | Best for | Convenience Constructors |
| --- | --- | --- |
| `LineChart` | Trends, multi-series comparisons, dashed targets | `LineChart.single(...)` |
| `AreaChart` | Volume, growth curves, stacked channel breakdowns | `AreaChart.single(...)` |
| `BarChart` | Categorical comparisons, grouped or stacked, vertical/horizontal | `BarChart.single(...)` |
| `PieChart` | Shares, proportions, KPI rings, semicircle gauges | `PieChart.donut(...)`, `PieChart.semicircle(...)` |
| `SparklineChart` | Compact inline KPI cards & table rows (no axes overhead) | — |
| `RadarChart` | Multi-variable comparisons across spider/web axes | — |
| `GaugeChart` | Radial score meters, SLA/CPU gauges, segmented thresholds | — |
| `ProgressRingsChart` | Concentric activity & goal completion rings | — |
| `HeatmapChart` | 2D intensity grids & contribution calendars | — |
| `FunnelChart` | Conversion funnels with automatic `%` drop-off badges | — |
| `CandlestickChart` | OHLC financial price charts with bullish/bearish coloring | — |
| `ScatterChart` | X/Y correlation & multi-series bubble charts | — |
| `ChartCard` | Ready-made card shell with title, subtitle, KPI & delta pill | — |
| `ChartLegend` | Standalone interactive series toggle pills | — |

---

## Copy-Paste Examples

### Multi-Series Line Chart (with glow, dashed target & pill threshold)

```dart
LineChart(
  labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul'],
  curve: ChartCurve.smooth, // smooth | linear | step | stepBefore | stepAfter
  showLegend: true,
  valueFormatter: (v) => '\$${formatCompactNumber(v)}',
  referenceLines: const [
    ReferenceLine(
      value: 30000,
      label: 'Goal 30K',
      labelAlignment: ReferenceLineAlignment.left,
    ),
  ],
  series: const [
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
  ],
)
```

### Stacked Area Chart

```dart
AreaChart(
  labels: const ['Jan', 'Feb', 'Mar', 'Apr', 'May'],
  stacked: true,
  showLegend: true,
  series: const [
    ChartSeries(id: 'organic', label: 'Organic', values: [420, 510, 480, 620, 740]),
    ChartSeries(id: 'paid', label: 'Paid', values: [180, 240, 210, 290, 340]),
  ],
)
```

### Grouped / Stacked / Horizontal Bar Chart

```dart
BarChart(
  labels: const ['Q1', 'Q2', 'Q3', 'Q4'],
  mode: BarChartMode.grouped, // grouped | stacked
  orientation: Axis.vertical, // vertical | horizontal
  barRadius: 6,
  showValues: true,
  showLegend: true,
  referenceLines: const [
    ReferenceLine(value: 200, label: 'Target'),
  ],
  series: const [
    ChartSeries(id: 'desktop', label: 'Desktop', values: [145, 190, 220, 260]),
    ChartSeries(id: 'mobile', label: 'Mobile', values: [95, 150, 185, 240]),
  ],
)
```

### Donut & Semicircle Charts

```dart
PieChart.donut(
  slices: const [
    PieSlice(id: 'pro', label: 'Pro', value: 54),
    PieSlice(id: 'team', label: 'Team', value: 28),
    PieSlice(id: 'enterprise', label: 'Enterprise', value: 18),
  ],
  showLegend: true,
  centerBuilder: (context, activeIndex, activeSlice, total) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          activeSlice != null
              ? '${((activeSlice.value / total) * 100).round()}%'
              : r'$128K',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(activeSlice?.label ?? 'Total ARR'),
      ],
    );
  },
)

// Semicircle (180°) gauge-style donut:
PieChart.semicircle(
  slices: const [
    PieSlice(id: 'used', label: 'Used', value: 72),
    PieSlice(id: 'free', label: 'Free', value: 28),
  ],
)
```

### Inline KPI Sparkline

```dart
ChartCard(
  title: 'Active Users',
  kpiValue: '18.4K',
  delta: '+14.2%',
  deltaPositive: true,
  height: 44,
  child: const SparklineChart(
    values: [12, 14, 13, 16, 15, 19, 22, 24],
    autoTrendColor: true, // emerald when up, rose when down
    glow: true,
  ),
)
```

### Custom Floating Tooltip

```dart
LineChart.single(
  values: const [10, 24, 18, 36, 42],
  labels: const ['M', 'T', 'W', 'T', 'F'],
  tooltipBuilder: (context, data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text('${data.title}: ${data.entries.first.valueText} pts'),
      ),
    );
  },
)
```

---

## Theming (`ChartProvider` & `ThemeExtension`)

Built-in palettes:
`defaultPalette` · `violet` · `emerald` · `amber` · `rose` · `ocean` · `vivid`

### Option A — `ChartProvider`

```dart
ChartProvider(
  palette: ChartPaletteName.emerald,
  mode: ChartThemeMode.system, // system | light | dark
  child: MyDashboard(),
)
```

### Option B — Standard Flutter `ThemeExtension`

```dart
MaterialApp(
  theme: ThemeData.light().copyWith(
    extensions: [
      ChartThemeData.light(palette: ChartPaletteName.ocean).copyWith(
        animationDuration: const Duration(milliseconds: 450),
        enableHaptics: false,
      ),
    ],
  ),
  home: MyDashboard(),
);
```

See [doc/guides.md](doc/guides.md) for custom palettes, number formatting, performance tuning, and building custom charts on top of the core math engine (`LinearScale`, `BandScale`, `computeNiceTicks`, `buildCurvePath`).

---

## Interactive Gallery & Code Viewer

Every card in the `example/` app includes a **Code** button with a copy-to-clipboard Dart snippet, live palette chips, and a dark-mode toggle.

```bash
cd example
flutter run -d chrome    # or -d windows / ios / android
```

---

## Performance & Accessibility

- **Zero per-frame `PathMetrics` overhead** for entrance reveals and grid/crosshair dashed lines.
- **Bounded text layout caching** (`ChartTextPainterCache`) skips redundant `TextPainter.layout()` shaping across animation frames and scrub gestures.
- **Reduced motion built-in:** honors `MediaQuery.disableAnimationsOf(context)` automatically — or pass `animation: ChartAnimationConfig.none` to disable explicitly.
- **Semantic labels:** override `semanticLabel` on any chart for tailored screen-reader announcements.

---

## Roadmap

- **v0.2.0:** `RadarChart`, `RadialBarChart`, `ProgressRingsChart`, `GaugeChart`
- **v0.3.0:** `CandlestickChart`, `HeatmapChart`, `CalendarHeatmapChart`, `FunnelChart`, `ScatterChart`, `ComboChart`
