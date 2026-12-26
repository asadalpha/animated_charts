/// Cohesive, animated, zero-dependency Flutter chart kit with unified theming,
/// smooth `CustomPainter` rendering, and tactile touch scrubbing.
library;

// Animation
export 'src/animation/chart_animation.dart';

// Cartesian charts
export 'src/charts/cartesian/area_chart.dart';
export 'src/charts/cartesian/bar_chart.dart';
export 'src/charts/cartesian/line_chart.dart';
export 'src/charts/cartesian/scatter_chart.dart';
export 'src/charts/cartesian/sparkline_chart.dart';

// Circular & polar charts
export 'src/charts/circular/pie_chart.dart';
export 'src/charts/polar/gauge_chart.dart';
export 'src/charts/polar/progress_rings_chart.dart';
export 'src/charts/polar/radar_chart.dart';

// Matrix, flow & financial charts
export 'src/charts/financial/candlestick_chart.dart';
export 'src/charts/flow/funnel_chart.dart';
export 'src/charts/matrix/heatmap_chart.dart';

// Core math & models
export 'src/core/bounds.dart';
export 'src/core/chart_data.dart';
export 'src/core/curves.dart';
export 'src/core/formatters.dart';
export 'src/core/render_cache.dart';
export 'src/core/scales.dart';
export 'src/core/ticks.dart';

// Interaction
export 'src/interaction/chart_legend.dart';
export 'src/interaction/chart_tooltip.dart';

// Theming
export 'src/theme/chart_palette.dart';
export 'src/theme/chart_provider.dart';
export 'src/theme/chart_theme.dart';

// Convenience widgets
export 'src/widgets/chart_card.dart';
