import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/core/router/routes.dart';

import '../helpers/pump_app.dart';
import '../helpers/screen_data.dart';

/// Flutter's own accessibility guidelines on every main screen, with data,
/// in both languages: tap targets of at least 48x48, a label on everything
/// tappable (what a screen reader says), and readable text contrast (in
/// English; see below). Then
/// each screen at twice the text size, where a layout that overflows fails
/// the test by itself.
///
/// This checks structure, not experience: a real TalkBack pass on a phone
/// is still needed before a release (it is on the release checklist).
void main() {
  // One in-memory database per test, each closed before the next opens.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  const Map<String, String> screens = <String, String>{
    'Home': Routes.home,
    'Workouts': Routes.tracker,
    'Library': Routes.library,
    'Timer': Routes.timer,
    'Progress': Routes.progress,
    'Settings': Routes.settings,
  };

  for (final String language in <String>['en', 'ar']) {
    for (final MapEntry<String, String> screen in screens.entries) {
      testWidgets('${screen.key} ($language) meets the guidelines',
          (WidgetTester tester) async {
        final AppDatabase db = await _open(tester, screen.value, language);
        // Released even when a check fails, inside the test: left active,
        // it failed every later test too (seen in CI, 2026-12-20), and a
        // tearDown runs after the framework's own check for it.
        final SemanticsHandle semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // The contrast guideline samples rendered pixels. The test font
          // has no Arabic glyphs, and on Linux it read a pair whose
          // contrast is 9.00:1 as 3.11:1. So Arabic screens are not
          // sampled; the colour pairs themselves are checked exactly, in
          // both themes, by test/unit/theme_contrast_test.dart.
          if (language == 'en') {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          }
        } finally {
          semantics.dispose();
        }
        await _close(tester, db);
      });
    }
  }

  for (final MapEntry<String, String> screen in screens.entries) {
    for (final String language in <String>['en', 'ar']) {
      testWidgets('${screen.key} ($language) fits at twice the text size',
          (WidgetTester tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        // An overflow is reported by the framework, with the widget that
        // overflowed, and fails the test by itself.
        final AppDatabase db = await _open(tester, screen.value, language);
        await _close(tester, db);
      });
    }
  }
}

Future<AppDatabase> _open(
  WidgetTester tester,
  String location,
  String language,
) async {
  final AppDatabase db = AppDatabase.forTesting();
  await tester.runAsync(() => seedScreens(db));
  await pumpApp(
    tester,
    initialLocation: location,
    surfaceSize: const Size(390, 844),
    overrides: [appDatabaseProvider.overrideWithValue(db)],
    prefs: <String, Object>{
      'exercise_seed_version': 999999,
      'app_locale': language,
    },
    awaitDatabase: true,
  );
  await tester.pump(const Duration(milliseconds: 400));
  return db;
}

/// The teardown `pumpApp(awaitDatabase: true)` asks for.
Future<void> _close(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
  await tester.runAsync(db.close);
}
