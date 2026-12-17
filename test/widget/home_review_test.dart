import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/core/services/clock.dart';
import 'package:ironyx/core/widgets/app_card.dart';
import 'package:ironyx/core/widgets/trend_badge.dart';

import '../helpers/pump_app.dart';

/// What the Home review of 2026-12-17 found, one test each.
void main() {
  late AppDatabase database;

  // Monday of a week starting on Monday.
  final DateTime monday = DateTime(2026, 12, 14, 9);
  final DateTime thursday = DateTime(2026, 12, 17, 15);

  setUp(() async {
    database = AppDatabase.forTesting();
    await ExerciseDao(database).upsertExercises([
      ExercisesTableCompanion.insert(
        id: 'bench',
        slug: 'bench',
        name: 'Bench Press',
        category: 'strength',
        difficulty: 'intermediate',
        movementPattern: 'horizontalPush',
        seedVersion: 1,
      ),
    ]);
  });

  Future<void> workout(
    String id,
    DateTime at, {
    double weightKg = 80,
    int reps = 5,
    int sets = 1,
  }) =>
      WorkoutDao(database).insertWorkout(
        WorkoutsTableCompanion.insert(
          id: id,
          startedAt: at,
          endedAt: Value(at.add(const Duration(minutes: 55))),
          totalVolumeKg: Value(weightKg * reps * sets),
          durationSeconds: const Value(3300),
        ),
        [
          WorkoutExercisesTableCompanion.insert(
            id: '${id}_ex',
            workoutId: id,
            exerciseId: 'bench',
            orderIndex: 0,
          ),
        ],
        [
          for (int i = 0; i < sets; i++)
            WorkoutSetsTableCompanion.insert(
              id: '${id}_$i',
              workoutExerciseId: '${id}_ex',
              setIndex: i,
              weightKg: weightKg,
              reps: reps,
              isCompleted: const Value(true),
            ),
        ],
      );

  Future<void> timer(String presetName, DateTime at) =>
      database.into(database.timerSessionsTable).insert(
            TimerSessionsTableCompanion.insert(
              id: presetName,
              presetName: presetName,
              startedAt: at,
              plannedDurationSeconds: 720,
              actualDurationSeconds: const Value(720),
              totalIntervals: 10,
            ),
          );

  Future<void> open(
    WidgetTester tester,
    DateTime Function() now, {
    String language = 'en',
    Map<String, Object> prefs = const <String, Object>{},
    Size size = const Size(400, 1600),
  }) async {
    await pumpApp(
      tester,
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(now),
      ],
      prefs: <String, Object>{
        'exercise_seed_version': 999999,
        'app_locale': language,
        'week_start': 'monday',
        ...prefs,
      },
      surfaceSize: size,
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await database.close();
  }

  testWidgets('"Today" does not outlive the day on an open app',
      (tester) async {
    DateTime now = DateTime(2026, 12, 17, 20);
    await workout('w', DateTime(2026, 12, 17, 18));
    await timer('Tabata', DateTime(2026, 12, 17, 19));
    await database.into(database.bodyMetricsTable).insert(
          BodyMetricsTableCompanion.insert(
            id: 'm',
            date: DateTime.utc(2026, 12, 17),
            weightKg: 81.4,
          ),
        );
    await open(tester, () => now);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Today · 55m'), findsOneWidget);
    expect(find.text('Tabata · Today'), findsOneWidget);

    now = DateTime(2026, 12, 18, 7);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.textContaining('Today'), findsNothing);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Yesterday · 55m'), findsOneWidget);
    expect(find.text('Tabata · Yesterday'), findsOneWidget);
    await close(tester);
  });

  group('a break', () {
    testWidgets('eight days is a week, as the start card says', (tester) async {
      await workout('w', DateTime(2026, 12, 6, 18));
      await open(tester, () => monday);

      expect(find.text('Last workout: 8 days ago'), findsOneWidget);
      expect(find.text('No workouts for a week'), findsOneWidget);
      expect(find.textContaining('Last week '), findsNothing);
      expect(find.byType(TrendBadge), findsNothing);
      await close(tester);
    });

    testWidgets('is in the same words as the rest of the app in Arabic',
        (tester) async {
      await workout('w', DateTime(2026, 11, 29, 18));
      await open(tester, () => monday, language: 'ar');

      expect(find.text('لا جلسات منذ أسبوعين'), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('a workout dated in the future is left out of Home',
      (tester) async {
    await workout('done', DateTime(2026, 12, 14, 18));
    await workout('tomorrow', DateTime(2026, 12, 18, 18));
    await workout('next-week', DateTime(2026, 12, 25, 18));
    await open(tester, () => thursday);

    expect(find.text('Last workout: 3 days ago'), findsOneWidget);
    expect(find.text('Monday · 55m'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('1 workout'), findsOneWidget, reason: 'this month');
    // One ticked day: Monday's.
    expect(find.byIcon(Icons.check), findsOneWidget);
    await close(tester);
  });

  group('training without weight', () {
    testWidgets('is counted in sets', (tester) async {
      await workout('a', DateTime(2026, 12, 7, 18), weightKg: 0, sets: 9);
      await workout('b', DateTime(2026, 12, 14, 18), weightKg: 0, sets: 5);
      await workout('c', DateTime(2026, 12, 16, 18), weightKg: 0, sets: 4);
      await open(tester, () => thursday);

      expect(find.text('SETS'), findsOneWidget);
      expect(find.text('9'), findsOneWidget, reason: 'this week only');
      expect(find.text('4 sets'), findsOneWidget, reason: 'the last workout');
      expect(find.text('0 kg'), findsNothing);
      await close(tester);
    });

    testWidgets('a lifter\'s empty week is still kilograms', (tester) async {
      await workout('a', DateTime(2026, 12, 9, 18));
      await open(tester, () => monday);

      expect(find.text('VOLUME'), findsOneWidget);
      expect(find.text('0 kg'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a lifter\'s week of pull-ups is sets, with no 100% drop',
        (tester) async {
      await workout('a', DateTime(2026, 12, 7, 18));
      await workout('b', DateTime(2026, 12, 16, 18), weightKg: 0, sets: 6);
      await open(tester, () => thursday);

      expect(find.text('6'), findsOneWidget);
      expect(find.text('6 sets'), findsOneWidget);
      expect(find.byType(TrendBadge), findsNothing);
      expect(find.text('Last week 400 kg'), findsOneWidget);
      await close(tester);
    });
  });

  group('the last timer', () {
    testWidgets('names a built-in preset in Arabic', (tester) async {
      await workout('w', DateTime(2026, 12, 14, 18));
      await timer('Strength', DateTime(2026, 12, 16, 19));
      await open(tester, () => thursday, language: 'ar');

      expect(find.text('قوة · أمس'), findsOneWidget);
      await close(tester);
    });

    testWidgets('keeps a name the user typed', (tester) async {
      await workout('w', DateTime(2026, 12, 14, 18));
      await timer('Leg day', DateTime(2026, 12, 16, 19));
      await open(tester, () => thursday, language: 'ar');

      expect(find.text('Leg day · أمس'), findsOneWidget);
      await close(tester);
    });
  });

  group('an open workout', () {
    Map<String, Object> draft(DateTime startedAt) => <String, Object>{
          'active_workout_draft': jsonEncode(<String, Object>{
            'id': 'd',
            'startedAt': startedAt.toUtc().toIso8601String(),
            'exercises': <Object>[],
          }),
        };

    testWidgets('started today says the time', (tester) async {
      await open(
        tester,
        () => thursday,
        prefs: draft(DateTime(2026, 12, 17, 14, 20)),
      );
      expect(find.text('Started: 2:20 PM'), findsOneWidget);
      await close(tester);
    });

    testWidgets('left open since yesterday says so', (tester) async {
      await open(
        tester,
        () => thursday,
        prefs: draft(DateTime(2026, 12, 16, 18, 10)),
      );
      expect(find.text('Started: Yesterday, 6:10 PM'), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('the goal cannot be read backwards in Arabic', (tester) async {
    await workout('w', DateTime(2026, 12, 14, 18));
    await open(tester, () => thursday, language: 'ar');

    expect(find.text('1 من 3'), findsOneWidget);
    expect(find.text('1 / 3'), findsNothing);
    expect(find.text('مساء الخير'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the small chart says what it shows', (tester) async {
    await workout('a', DateTime(2026, 11, 10, 18));
    await workout('b', DateTime(2026, 12, 8, 18));
    await open(tester, () => thursday);

    expect(find.text('Last 8 weeks'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the strength tile asks for the set it needs', (tester) async {
    await workout('w', DateTime(2026, 12, 14, 18), reps: 15);
    await open(tester, () => thursday);

    expect(find.text('Log a weighted set of 1 to 12 reps'), findsOneWidget);
    await close(tester);
  });

  group('a screen reader', () {
    testWidgets('hears the change, its direction and each figure once',
        (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await workout('a', DateTime(2026, 12, 8, 18), weightKg: 100);
      await workout('b', DateTime(2026, 12, 15, 18), weightKg: 120);
      await open(tester, () => thursday);

      final String week = tester
          .getSemantics(find.bySemanticsLabel(RegExp('^This week, ')))
          .label;
      expect(
        week,
        startsWith(
          'This week, 600 kg, 1 workout, up 20 percent, '
          'Same point last week: 500 kg',
        ),
      );
      expect('600 kg'.allMatches(week), hasLength(1));
      expect(week, contains('Wednesday: no workouts'));
      expect(week, contains('Thursday: no workouts. Today'));
      expect(week, contains('Friday: still to come'));

      expect(
        tester
            .getSemantics(find.bySemanticsLabel(RegExp('^Last workout, ')))
            .label,
        'Last workout, 600 kg, Tuesday · 55m',
      );
      expect(
        tester
            .getSemantics(find.bySemanticsLabel(RegExp('^Body weight, ')))
            .label,
        'Body weight, no data, Not recorded',
      );
      handle.dispose();
      await close(tester);
    });

    testWidgets('can still open a tile', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await workout('a', DateTime(2026, 12, 15, 18));
      await open(tester, () => thursday);

      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^Streak, '))),
        isSemantics(isButton: true, hasTapAction: true),
      );
      handle.dispose();
      await close(tester);
    });
  });

  testWidgets('tiles side by side are the same height, at large text too',
      (tester) async {
    await workout('w', DateTime(2026, 12, 6, 18));
    for (final double scale in <double>[1, 2]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await open(tester, () => monday, size: const Size(360, 2600));

      double height(String title) => tester
          .getSize(
            find.ancestor(of: find.text(title), matching: find.byType(AppCard)),
          )
          .height;
      expect(height('STREAK'), height('THIS MONTH'), reason: 'at $scale');
      expect(height('EST. 1RM'), height('BODY WEIGHT'), reason: 'at $scale');
      expect(tester.takeException(), isNull);
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    await close(tester);
  });
}
