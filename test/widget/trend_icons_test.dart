import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/widgets/empty_state.dart';
import 'package:ironyx/core/widgets/metric_block.dart';
import 'package:ironyx/core/widgets/metric_explainer.dart';
import 'package:ironyx/features/progress/presentation/widgets/progress_charts.dart';
import 'package:ironyx/features/progress/presentation/widgets/progress_visuals.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// Trend icons and the line chart in Arabic, where time still runs left to
/// right on the charts.
void main() {
  Future<void> pumpArabic(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The way an icon is really drawn: its own direction, or the locale's.
  TextDirection drawn(WidgetTester tester, IconData icon) {
    final Finder finder = find.byIcon(icon);
    return tester.widget<Icon>(finder).textDirection ??
        Directionality.of(tester.element(finder));
  }

  for (final (String name, Widget Function(IconData) build)
      in <(String, Widget Function(IconData))>[
    (
      'ProgressIconChip',
      (i) => ProgressIconChip(icon: i, color: Colors.green),
    ),
    ('MetricBlock', (i) => MetricBlock(label: 'l', value: '1', icon: i)),
    ('EmptyState', (i) => EmptyState(icon: i, title: 't', message: 'm')),
  ]) {
    testWidgets('$name never flips a trend icon', (tester) async {
      await pumpArabic(tester, build(Icons.trending_up_rounded));
      expect(drawn(tester, Icons.trending_up_rounded), TextDirection.ltr);

      // Others still follow the locale: a back arrow has to flip.
      await pumpArabic(tester, build(Icons.arrow_back));
      expect(drawn(tester, Icons.arrow_back), TextDirection.rtl);
    });
  }

  testWidgets('nor does the explainer sheet', (tester) async {
    await pumpArabic(
      tester,
      const MetricInfoButton(
        explainer: MetricExplainer(
          title: 't',
          summary: 's',
          icon: Icons.trending_up_rounded,
        ),
      ),
    );
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(drawn(tester, Icons.trending_up_rounded), TextDirection.ltr);
  });

  testWidgets('value labels stay clear of the first dot', (tester) async {
    await pumpArabic(
      tester,
      DatedLineChart(
        ordered: <DatedPoint>[
          for (final (int day, double v) in <(int, double)>[(1, 40), (30, 78)])
            DatedPoint(
              date: DateTime(2026, 11, day),
              value: v,
              tooltip: '$v',
              isPersonalRecord: true,
            ),
        ],
        axisLabel: (v) => v.toStringAsFixed(0),
      ),
    );

    // fl_chart's own plot area, which it does not export. A record's dot and
    // ring reach 7 outside it when the point is on its edge.
    final Finder plot = find.byWidgetPredicate(
      (Widget w) => w.runtimeType.toString() == 'LineChartLeaf',
    );
    expect(
      tester.getTopRight(find.text('40')).dx,
      lessThanOrEqualTo(tester.getTopLeft(plot).dx - 7),
    );
  });
}
