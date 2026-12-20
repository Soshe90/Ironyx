import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/providers.dart';
import 'package:ironyx/features/library/presentation/exercise_picker_sheet.dart';
import 'package:ironyx/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// "No exercises found" in the picker fits a short space: above the
/// keyboard it overflowed by 28 px on an Android 12 emulator
/// (workout_journey_test, 2026-12-20). Opened as the app opens it, as a
/// scroll-controlled bottom sheet, with a search that matches nothing.
void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  // The short phone with the keyboard up is the case that overflowed (80
  // px here on the old code). A second, tall-phone case passed alone but
  // not after this one, from state the harness carried over, and added
  // nothing, so it was left out.
  const String what = 'a short phone with the keyboard up';
  const Size screen = Size(360, 640);
  const double keyboard = 280;
  testWidgets('the empty result fits $what', (WidgetTester tester) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final AppDatabase db = AppDatabase.forTesting();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const ExercisePickerSheet(),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(
      find.descendant(
        of: find.byType(ExercisePickerSheet),
        matching: find.byType(TextField),
      ),
      'zzzzqqqq',
    );
    // The catalogue query is real database work, and the search waits
    // out its typing delay first.
    for (int i = 0;
        i < 30 && find.text('No exercises found').evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }

    // An overflow is reported as an error and fails the test by itself.
    expect(find.text('No exercises found'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  });
}
