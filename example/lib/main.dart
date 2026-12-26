import 'package:animated_charts/animated_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/bar_screen.dart';
import 'screens/line_area_screen.dart';
import 'screens/more_charts_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/pie_screen.dart';
import 'screens/radial_screen.dart';

void main() {
  runApp(const AnimatedChartsGalleryApp());
}

class AnimatedChartsGalleryApp extends StatefulWidget {
  const AnimatedChartsGalleryApp({super.key});

  @override
  State<AnimatedChartsGalleryApp> createState() =>
      _AnimatedChartsGalleryAppState();
}

class _AnimatedChartsGalleryAppState extends State<AnimatedChartsGalleryApp> {
  ThemeMode _themeMode = ThemeMode.light;
  ChartPaletteName _palette = ChartPaletteName.violet;
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7C3AED),
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFA78BFA),
      brightness: Brightness.dark,
      surface: const Color(0xFF090D16),
    );

    return MaterialApp(
      title: 'animated_charts Gallery',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: darkScheme,
        scaffoldBackgroundColor: const Color(0xFF020617),
        useMaterial3: true,
      ),
      home: ChartProvider(
        palette: _palette,
        mode: ChartThemeMode.system,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              'animated_charts',
              style:
                  TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.4),
            ),
            actions: [
              IconButton(
                tooltip: 'Toggle Light/Dark',
                onPressed: () {
                  setState(() {
                    _themeMode = _themeMode == ThemeMode.dark
                        ? ThemeMode.light
                        : ThemeMode.dark;
                  });
                },
                icon: Icon(
                  _themeMode == ThemeMode.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
              const SizedBox(width: 8),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: _PaletteBar(
                selected: _palette,
                onSelected: (p) => setState(() => _palette = p),
              ),
            ),
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: const [
              OverviewScreen(),
              LineAreaScreen(),
              BarScreen(),
              PieScreen(),
              RadialScreen(),
              MoreChartsScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard_rounded),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.show_chart_rounded),
                label: 'Line',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_rounded),
                label: 'Bar',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline_rounded),
                selectedIcon: Icon(Icons.pie_chart_rounded),
                label: 'Pie',
              ),
              NavigationDestination(
                icon: Icon(Icons.radar_rounded),
                label: 'Radial',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                label: 'More',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaletteBar extends StatelessWidget {
  const _PaletteBar({required this.selected, required this.onSelected});

  final ChartPaletteName selected;
  final ValueChanged<ChartPaletteName> onSelected;

  String _label(ChartPaletteName name) => switch (name) {
        ChartPaletteName.defaultPalette => 'Default',
        ChartPaletteName.violet => 'Violet',
        ChartPaletteName.emerald => 'Emerald',
        ChartPaletteName.amber => 'Amber',
        ChartPaletteName.rose => 'Rose',
        ChartPaletteName.ocean => 'Ocean',
        ChartPaletteName.vivid => 'Vivid',
      };

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        scrollDirection: Axis.horizontal,
        itemCount: ChartPaletteName.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = ChartPaletteName.values[index];
          final swatch = ChartPalette.of(p).colorsFor(brightness).first;
          final active = p == selected;
          return ChoiceChip(
            showCheckmark: false,
            label: Text(
              _label(p),
              style: TextStyle(
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            avatar: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
            ),
            selected: active,
            onSelected: (_) => onSelected(p),
          );
        },
      ),
    );
  }
}

/// Shared gallery wrapper backed by [ChartCard], adding a quick copy-code modal
/// when [codeSnippet] is provided.
class GalleryCard extends StatelessWidget {
  const GalleryCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.kpiValue,
    this.delta,
    this.deltaPositive = true,
    this.codeSnippet,
    this.trailing,
    this.height = 240,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final String? kpiValue;
  final String? delta;
  final bool deltaPositive;
  final String? codeSnippet;
  final Widget? trailing;
  final double height;

  @override
  Widget build(BuildContext context) {
    final Widget? action = trailing ??
        (codeSnippet == null
            ? null
            : OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
                onPressed: () => _showCodeDialog(context, title, codeSnippet!),
                icon: const Icon(Icons.code_rounded, size: 15),
                label: const Text('Code', style: TextStyle(fontSize: 12)),
              ));

    return ChartCard(
      title: title,
      subtitle: subtitle,
      kpiValue: kpiValue,
      delta: delta,
      deltaPositive: deltaPositive,
      trailing: action,
      height: height,
      child: child,
    );
  }
}

void _showCodeDialog(BuildContext context, String title, String snippet) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
      return AlertDialog(
        title: Text('$title — Dart Snippet'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                snippet,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: snippet));
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied snippet to clipboard')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy'),
          ),
        ],
      );
    },
  );
}
