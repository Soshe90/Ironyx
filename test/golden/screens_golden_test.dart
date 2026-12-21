@Tags(<String>['golden'])
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/core/router/routes.dart';

import '../helpers/golden_fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_data.dart';

/// Renders each screen against seeded data and writes a PNG per screen.
///
/// This is a review harness, not an assertion suite. It is skipped by
/// default (see dart_test.yaml); refresh the PNGs with:
///
///   flutter test --tags golden --update-goldens --run-skipped
///
/// The `--run-skipped` is required: selecting a tag does not override the
/// skip configured for it.
///
/// Without real fonts every glyph renders as a filled box, so Roboto and
/// MaterialIcons are loaded from the Flutter cache before anything pumps.
void main() {
  setUpAll(loadGoldenFonts);

  group('screens', () {
    late AppDatabase database;

    setUp(() async {
      database = AppDatabase.forTesting();
      await seedScreens(database);
    });

    Future<void> disposeApp(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
      await database.close();
    }

    const Size phone = Size(390, 1000);

    Future<void> shoot(
      WidgetTester tester,
      String name,
      String location, {
      Size size = phone,
      Map<String, Object> extraPrefs = const <String, Object>{},
    }) async {
      await pumpApp(
        tester,
        initialLocation: location,
        surfaceSize: size,
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        prefs: <String, Object>{
          'exercise_seed_version': 999999,
          ...extraPrefs,
        },
      );
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('$name.png'),
      );
      await disposeApp(tester);
    }

    testWidgets('dashboard', (t) => shoot(t, 'dashboard', Routes.home));
    testWidgets('tracker', (t) => shoot(t, 'tracker', Routes.tracker));
    testWidgets('library', (t) => shoot(t, 'library', Routes.library));
    testWidgets('timer', (t) => shoot(t, 'timer', Routes.timer));
    testWidgets('progress', (t) => shoot(t, 'progress', Routes.progress));
    testWidgets('settings', (t) => shoot(t, 'settings', Routes.settings));

    testWidgets(
      'active workout',
      (t) => shoot(
        t,
        'active_workout',
        Routes.activeWorkout,
        extraPrefs: <String, Object>{'active_workout_draft': _draftJson()},
      ),
    );

    testWidgets(
      'workout detail',
      (t) => shoot(t, 'workout_detail', '/workout/w1'),
    );

    testWidgets(
      'program detail',
      (t) => shoot(t, 'program_detail', '/program/p1'),
    );

    testWidgets(
      'program editor',
      (t) => shoot(t, 'program_editor', '/program/p1/edit'),
    );

    testWidgets(
      'dashboard tablet',
      (t) => shoot(t, 'dashboard_tablet', Routes.home,
          size: const Size(900, 1000)),
    );

    testWidgets(
      'library tablet',
      (t) => shoot(t, 'library_tablet', Routes.library,
          size: const Size(900, 1000)),
    );
  });
}

/// A draft with a part-logged exercise, so the active-workout screen shows
/// its table rather than its empty state.
String _draftJson() => jsonEncode(<String, dynamic>{
      'id': 'draft1',
      'startedAt': DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 23))
          .toIso8601String(),
      'exercises': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'de1',
          'exerciseId': 'bench',
          'name': 'Barbell Bench Press',
          'isWarmup': false,
          'sets': <Map<String, dynamic>>[
            for (final (String id, double w, int r, bool done)
                in <(String, double, int, bool)>[
              ('s1', 60, 10, true),
              ('s2', 80, 8, true),
              ('s3', 90, 6, false),
            ])
              <String, dynamic>{
                'id': id,
                'weightKg': w,
                'reps': r,
                'isCompleted': done,
                'isWarmup': false,
              },
          ],
        },
        <String, dynamic>{
          'id': 'de2',
          'exerciseId': 'squat',
          'name': 'Back Squat',
          'isWarmup': false,
          'sets': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 's4',
              'weightKg': 100.0,
              'reps': 5,
              'isCompleted': false,
              'isWarmup': false,
            },
          ],
        },
      ],
    });
