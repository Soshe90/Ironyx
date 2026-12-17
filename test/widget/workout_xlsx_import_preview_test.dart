import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/formatters/unit_formatters.dart';
import 'package:ironyx/core/services/workout_xlsx_import_service.dart';
import 'package:ironyx/features/tracker/presentation/widgets/workout_xlsx_import_action.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// The XLSX import's confirm dialog body.
void main() {
  WorkoutXlsxImportResult result(List<DateTime> dates) =>
      WorkoutXlsxImportResult(
        workouts: <ImportedHistoricalWorkout>[
          for (final DateTime d in dates)
            ImportedHistoricalWorkout(
              date: d,
              exercises: <ImportedHistoricalExercise>[
                ImportedHistoricalExercise(
                  exerciseId: 'bench',
                  name: 'Bench',
                  sets: const <ImportedHistoricalSet>[
                    ImportedHistoricalSet(reps: 5, weightKg: 60),
                  ],
                ),
              ],
            ),
        ],
        unknownExercises: const <String>[],
        totalSets: dates.length,
      );

  Future<String> summaryIn(
    WidgetTester tester,
    Locale locale,
    WorkoutXlsxImportResult r,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WorkoutXlsxImportPreview(
            result: r,
            sourceUnit: WeightUnit.kg,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.widget<Text>(find.byType(Text).first).data!;
  }

  // The workbook's dates arrive as UTC midnight.
  final WorkoutXlsxImportResult range =
      result(<DateTime>[DateTime.utc(2026, 8, 24), DateTime.utc(2026, 11, 4)]);

  testWidgets('dates read as dates, not ISO strings', (tester) async {
    final String text = await summaryIn(tester, const Locale('en'), range);

    expect(text, isNot(contains('2026-08-24')));
    expect(text, contains('24 Aug 2026'));
    expect(text, contains('4 Nov 2026'));
  });

  testWidgets('says how many workouts are dated in the future', (tester) async {
    await summaryIn(
      tester,
      const Locale('en'),
      const WorkoutXlsxImportResult(
        workouts: <ImportedHistoricalWorkout>[],
        unknownExercises: <String>[],
        totalSets: 0,
        futureCount: 2,
      ),
    );
    expect(
      find.text("2 workouts are dated in the future and won't be imported."),
      findsOneWidget,
    );

    await summaryIn(tester, const Locale('en'), range);
    expect(find.textContaining('dated in the future'), findsNothing);
  });

  testWidgets('and in Arabic, in Arabic', (tester) async {
    final String text = await summaryIn(tester, const Locale('ar'), range);

    expect(text, isNot(contains('2026-11-04')));
    expect(text, contains('نوفمبر'));
  });

  testWidgets('one workout is not "1 workouts"', (tester) async {
    final WorkoutXlsxImportResult one = result(<DateTime>[
      DateTime.utc(2026, 11, 4),
    ]);

    expect(
      await summaryIn(tester, const Locale('en'), one),
      startsWith('1 workout · 1 set\n'),
    );
    expect(
      await summaryIn(tester, const Locale('ar'), one),
      startsWith('جلسة واحدة · مجموعة واحدة\n'),
    );
  });

  testWidgets('the unit question recommends neither unit', (tester) async {
    // It is asked before the file is read, and used to say that the file
    // "looks like it uses pounds" whatever was in it.
    WeightUnit? chosen;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                chosen = await WorkoutXlsxImportAction.chooseUnit(context),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();

    expect(find.textContaining('looks like'), findsNothing);
    expect(find.textContaining('recommended'), findsNothing);

    await tester.tap(find.text('Kilograms'));
    await tester.pumpAndSettle();
    expect(chosen, WeightUnit.kg);
  });

  testWidgets('with nothing to import it says there are no dates',
      (tester) async {
    final String text =
        await summaryIn(tester, const Locale('en'), result(const []));

    expect(text, contains('0 workouts · 0 sets'));
    expect(text, contains('No dates'));
  });
}
