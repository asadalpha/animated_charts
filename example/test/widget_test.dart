import 'package:animated_charts_example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Gallery renders KPI sparklines, code viewer, and switches all tabs',
      (tester) async {
    await tester.pumpWidget(const AnimatedChartsGalleryApp());
    await tester.pumpAndSettle();

    expect(find.text('animated_charts'), findsOneWidget);
    expect(find.text('Active Users'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Monthly Recurring Revenue'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Monthly Recurring Revenue'), findsOneWidget);

    await tester.tap(find.text('Code').first);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bar'));
    await tester.pumpAndSettle();
    expect(find.text('BarChart'), findsOneWidget);

    await tester.tap(find.text('Pie'));
    await tester.pumpAndSettle();
    expect(find.text('Pie / Donut Chart'), findsOneWidget);

    await tester.tap(find.text('Radial'));
    await tester.pumpAndSettle();
    expect(find.text('RadarChart'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('HeatmapChart'), findsOneWidget);
  });
}
