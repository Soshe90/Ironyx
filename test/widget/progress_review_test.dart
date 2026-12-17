import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/muscle_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/features/progress/presentation/widgets/lift_picker.dart';

import '../helpers/pump_app.dart';

/// What the Progress tab says in the cases the review of 2026-12-17 found
/// it wrong in: training the strength estimate leaves out, a history with
/// nothing to flag, and measurements older than the range.
void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase.forTesting();
    await MuscleDao(database).upsertAll([
      MusclesTableCompanion.insert(
        id: 'chest',
        name: 'chest',
        displayName: 'Chest',
      ),
    ]);
    final ExerciseDao exercises = ExerciseDao(database);
    for (final (String id, String pattern) in const <(String, String)>[
      ('press', 'horizontalPush'),
      ('row', 'horizontalPull'),
    ]) {
      await exercises.upsertExercises([
        ExercisesTableCompanion.insert(
          id: id,
          slug: id,
          name: id == 'press' ? 'Press' : 'Row',
          category: 'strength',
          difficulty: 'beginner',
          movementPattern: pattern,
          seedVersion: 1,
        ),
      ]);
      await exercises.replaceMuscleLinks(id, [
        ExerciseMusclesTableCompanion.insert(
          id: '${id}_m',
          exerciseId: id,
          muscleId: 'chest',
          role: 'primary',
        ),
      ]);
    }
  });

  /// One workout a week, newest first, of [pushSets] presses and
  /// [pullSets] rows.
  Future<void> train({
    required int weeks,
    required double kg,
    required int reps,
    int pushSets = 2,
    int pullSets = 2,
  }) async {
    final DateTime now = DateTime.now();
    for (int i = 0; i < weeks; i++) {
      final DateTime at = now.subtract(Duration(days: i * 7, hours: 2));
      await WorkoutDao(database).insertWorkout(
        WorkoutsTableCompanion.insert(
          id: 'w$i',
          startedAt: at,
          endedAt: Value(at.add(const Duration(hours: 1))),
          totalVolumeKg: Value(kg * reps * (pushSets + pullSets)),
        ),
        [
          for (final (int order, String id) in const ['press', 'row'].indexed)
            WorkoutExercisesTableCompanion.insert(
              id: 'w${i}_$id',
              workoutId: 'w$i',
              exerciseId: id,
              orderIndex: order,
            ),
        ],
        [
          for (final (String id, int sets) in <(String, int)>[
            ('press', pushSets),
            ('row', pullSets),
          ])
            for (int s = 0; s < sets; s++)
              WorkoutSetsTableCompanion.insert(
                id: 'w${i}_${id}_$s',
                workoutExerciseId: 'w${i}_$id',
                setIndex: s,
                weightKg: kg,
                reps: reps,
                isCompleted: const Value(true),
              ),
        ],
      );
    }
  }

  Future<void> weighIn({required int daysAgo, double kg = 80}) =>
      database.into(database.bodyMetricsTable).insert(
            BodyMetricsTableCompanion.insert(
              id: 'm$daysAgo',
              date: DateTime.now().subtract(Duration(days: daysAgo)),
              weightKg: kg,
            ),
          );

  Future<void> pump(WidgetTester tester) async {
    await pumpApp(
      tester,
      overrides: [appDatabaseProvider.overrideWithValue(database)],
      initialLocation: '/progress',
      prefs: const <String, Object>{'exercise_seed_version': 999999},
      surfaceSize: const Size(400, 8000),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await database.close();
  }

  for (final (String what, double kg, int reps) in const [
    ('bodyweight sets', 0.0, 8),
    ('sets of 15 reps', 40.0, 15),
  ]) {
    testWidgets('someone who trained only with $what sees their page',
        (tester) async {
      await train(weeks: 6, kg: kg, reps: reps);
      await pump(tester);

      expect(find.text('Your progress starts here'), findsNothing);
      expect(find.text('Consistency'), findsOneWidget);
      expect(find.textContaining('6 workouts · trained in 6'), findsOneWidget);
      expect(
        find.text('No weighted sets of 1 to 12 reps in this period. '
            'Strength is estimated from those.'),
        findsOneWidget,
      );
      expect(find.byType(LiftPickerField), findsNothing);
      await close(tester);
    });
  }

  testWidgets('an empty list of insights says why', (tester) async {
    await train(weeks: 12, kg: 60, reps: 8);
    await pump(tester);
    expect(
        find.textContaining('Nothing to flag in this period'), findsOneWidget);
    expect(find.textContaining('Log a few more workouts'), findsNothing);
    // Twelve sessions that never changed: not "+0.0 kg/month".
    expect(find.text('No change · 12 sessions in this period'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a short history is asked for more workouts', (tester) async {
    await train(weeks: 1, kg: 60, reps: 8, pushSets: 3, pullSets: 1);
    await pump(tester);
    expect(find.textContaining('Log a few more workouts'), findsOneWidget);
    // Four sets are not a habit, so the card does not judge them.
    expect(find.textContaining('too few sets to judge'), findsOneWidget);
    expect(find.textContaining('more pushing ·'), findsNothing);
    await close(tester);
  });

  testWidgets('the balance card names the side that is ahead', (tester) async {
    await train(weeks: 8, kg: 60, reps: 8, pushSets: 4, pullSets: 1);
    await pump(tester);
    expect(find.text('more pushing · 32 sets / 8 sets'), findsOneWidget);
    expect(find.text('Balanced range: 0.75–1.33'), findsOneWidget);
    await close(tester);
  });

  testWidgets('weekly volume is an average per week, not the range total',
      (tester) async {
    // 60 kg x 8 x 4 sets = 1,920 kg in each week.
    await train(weeks: 14, kg: 60, reps: 8);
    await pump(tester);
    // Trained from the first week of the range, so over 90/7 weeks:
    // 13 sessions fall inside 90 days, 24,960 kg / 12.86.
    expect(find.text('1,941 kg / week'), findsOneWidget);
    expect(find.text('24,960 kg'), findsWidgets); // the summary card
    await close(tester);
  });

  testWidgets('measurements older than the range are said to exist',
      (tester) async {
    await train(weeks: 6, kg: 60, reps: 8);
    await weighIn(daysAgo: 120);
    await pump(tester);

    expect(find.text('No measurements yet'), findsNothing);
    expect(find.text('No recent measurements'), findsOneWidget);
    // Relative strength says why it has no figures.
    expect(
      find.textContaining('Your last weigh-in is more than 30 days old'),
      findsOneWidget,
    );

    await tester.tap(find.text('View all measurements'));
    await tester.pumpAndSettle();
    expect(find.text('80 kg'), findsOneWidget);
    await close(tester);
  });

  testWidgets('with no measurements at all, says so and nothing more',
      (tester) async {
    await train(weeks: 6, kg: 60, reps: 8);
    await pump(tester);
    expect(find.text('No measurements yet'), findsOneWidget);
    expect(find.text('View all measurements'), findsNothing);
    expect(find.textContaining('weigh-in is more than'), findsNothing);
    await close(tester);
  });
}
