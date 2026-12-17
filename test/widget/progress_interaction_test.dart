import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/muscle_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/core/widgets/app_card.dart';
import 'package:ironyx/core/widgets/segmented_pills.dart';
import 'package:ironyx/features/progress/presentation/sections/insights_section.dart';
import 'package:ironyx/features/progress/presentation/sections/strength_sections.dart';
import 'package:ironyx/features/progress/presentation/widgets/lift_picker.dart';
import 'package:ironyx/features/progress/presentation/widgets/progress_visuals.dart';

import '../helpers/pump_app.dart';
import '../helpers/stub_seeders.dart';

/// What a tap on the Progress page leads to: a strength row to that lift's
/// chart, an insight to the section it is about. And the lift chart's
/// caption, which only quotes a rate per month it can stand behind.
///
/// Seeded with twelve weekly sessions of bench and row (a long, steady
/// history), a press trained twice three days apart (a short one), and a
/// squat trained only before the range (a neglected group).
void main() {
  late AppDatabase database;

  const int sessions = 12;

  setUp(() async {
    database = AppDatabase.forTesting();
    await MuscleDao(database).upsertAll([
      for (final (String id, String name) in <(String, String)>[
        ('chest', 'Chest'),
        ('back', 'Back'),
        ('shoulders', 'Shoulders'),
        ('legs', 'Legs'),
      ])
        MusclesTableCompanion.insert(id: id, name: id, displayName: name),
    ]);
    final ExerciseDao exercises = ExerciseDao(database);
    for (final (
          String id,
          String slug,
          String name,
          String pattern,
          String muscle
        ) in <(String, String, String, String, String)>[
      (
        'bench',
        'barbell-bench-press',
        'Barbell Bench Press',
        'horizontalPush',
        'chest'
      ),
      ('row', 'seated-cable-row', 'Seated Cable Row', 'horizontalPull', 'back'),
      // Not catalogue slugs: the stored names are what is shown.
      ('press', 'test-press', 'Test Press', 'verticalPush', 'shoulders'),
      ('squat', 'test-squat', 'Test Squat', 'kneeDominant', 'legs'),
    ]) {
      await exercises.upsertExercises([
        ExercisesTableCompanion.insert(
          id: id,
          slug: slug,
          name: name,
          category: 'strength',
          difficulty: 'intermediate',
          movementPattern: pattern,
          seedVersion: 1,
        ),
      ]);
      await exercises.replaceMuscleLinks(id, [
        ExerciseMusclesTableCompanion.insert(
          id: '${id}_m',
          exerciseId: id,
          muscleId: muscle,
          role: 'primary',
        ),
      ]);
    }

    final WorkoutDao workouts = WorkoutDao(database);
    final DateTime now = DateTime.now();

    /// One workout of single five-rep sets, one per lift in [lifts].
    Future<void> session(
      String id,
      DateTime startedAt,
      Map<String, double> lifts,
    ) =>
        workouts.insertWorkout(
          WorkoutsTableCompanion.insert(
            id: id,
            startedAt: startedAt,
            endedAt: Value(startedAt.add(const Duration(minutes: 45))),
            totalVolumeKg: Value(
              lifts.values
                      .fold<double>(0, (double sum, double kg) => sum + kg) *
                  5,
            ),
          ),
          [
            for (final (int i, String lift) in lifts.keys.indexed)
              WorkoutExercisesTableCompanion.insert(
                id: '${id}_$lift',
                workoutId: id,
                exerciseId: lift,
                orderIndex: i,
              ),
          ],
          [
            for (final MapEntry<String, double> lift in lifts.entries)
              WorkoutSetsTableCompanion.insert(
                id: '${id}_${lift.key}_s',
                workoutExerciseId: '${id}_${lift.key}',
                setIndex: 0,
                weightKg: lift.value,
                reps: 5,
                isCompleted: const Value(true),
              ),
          ],
        );

    // Oldest first; the newest is an hour old and the heaviest.
    for (int i = 0; i < sessions; i++) {
      await session(
        'w$i',
        now.subtract(Duration(days: (sessions - 1 - i) * 7, hours: 1)),
        <String, double>{'bench': 60.0 + i * 2, 'row': 40.0 + i},
      );
    }
    // The press: twice, three days apart.
    await session('p0', now.subtract(const Duration(days: 4)),
        <String, double>{'press': 30});
    await session('p1', now.subtract(const Duration(days: 1)),
        <String, double>{'press': 32.5});
    // Before the three-month range: lighter bench and row, so both have
    // a previous best, and the only squats there are.
    for (final int daysAgo in <int>[100, 107]) {
      await session(
        'old$daysAgo',
        now.subtract(Duration(days: daysAgo)),
        <String, double>{'bench': 50, 'row': 35, 'squat': 80},
      );
    }
  });

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
    await database.close();
  }

  Future<void> pumpProgress(WidgetTester tester) async {
    await pumpApp(
      tester,
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        ...stubSeeders(),
      ],
      initialLocation: '/progress',
      surfaceSize: const Size(400, 800),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tapInPage(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  ScrollController controllerOf(WidgetTester tester) =>
      tester.widget<Scrollable>(find.byType(Scrollable).first).controller!;

  String? activeChapter(WidgetTester tester) {
    final Object? active = (tester.widget(
      find.byWidgetPredicate((Widget w) => w is ProgressChapterTabs),
    ) as ProgressChapterTabs<Object?>)
        .active;
    return active?.toString().split('.').last;
  }

  /// A row of the strength-change card, by its lift.
  Finder strengthRow(String lift) => find.descendant(
        of: find.byType(StrengthChangeSection),
        matching: find.text(lift),
      );

  /// The lift chart's card, and the lift its picker shows.
  final Finder liftCard = find.ancestor(
    of: find.byType(LiftPickerField),
    matching: find.byType(AppCard),
  );
  Finder chartShows(String lift) => find.descendant(
        of: find.byType(LiftPickerField),
        matching: find.textContaining(lift),
      );
  Finder inLiftCard(Finder matching) =>
      find.descendant(of: liftCard, matching: matching);

  group('a strength row', () {
    testWidgets('opens that lift in the chart, and brings the chart up',
        (tester) async {
      await pumpProgress(tester);

      await tapInPage(tester, strengthRow('Seated Cable Row'));
      expect(chartShows('Seated Cable Row'), findsOneWidget);
      // Scrolled to the chart, which is in the Strength chapter.
      expect(controllerOf(tester).offset, greaterThan(0));
      expect(activeChapter(tester), 'strength');
      expect(
        tester.getTopLeft(find.text('Estimated 1RM')).dy,
        lessThan(400),
      );

      await tapInPage(tester, strengthRow('Barbell Bench Press'));
      expect(chartShows('Barbell Bench Press'), findsOneWidget);
      expect(chartShows('Seated Cable Row'), findsNothing);
      await disposeApp(tester);
    });

    testWidgets('asked for twice still wins over the picker in between',
        (tester) async {
      await pumpProgress(tester);
      await tapInPage(tester, strengthRow('Seated Cable Row'));
      expect(chartShows('Seated Cable Row'), findsOneWidget);

      // Another lift from the chart's own picker.
      await tapInPage(tester, find.byType(LiftPickerField));
      await tapInPage(
        tester,
        find.descendant(
          of: find.byType(LiftPickerSheet),
          matching: find.text('Barbell Bench Press'),
        ),
      );
      expect(chartShows('Barbell Bench Press'), findsOneWidget);

      // The same row again: a notifier that only spoke on a new value
      // would leave the bench showing.
      await tapInPage(tester, strengthRow('Seated Cable Row'));
      expect(chartShows('Seated Cable Row'), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('leads to the 1RM view, whichever view was showing',
        (tester) async {
      await pumpProgress(tester);
      final Finder metricSwitch = find.descendant(
        of: liftCard,
        matching: find.byWidgetPredicate((Widget w) => w is SegmentedPills),
      );
      await tapInPage(
        tester,
        find.descendant(of: metricSwitch, matching: find.text('Volume')),
      );
      expect(inLiftCard(find.textContaining('/month')), findsNothing);

      await tapInPage(tester, strengthRow('Barbell Bench Press'));
      expect(inLiftCard(find.textContaining('/month')), findsOneWidget);
      await disposeApp(tester);
    });

    testWidgets('is a button to a screen reader', (tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpProgress(tester);
      await tester.ensureVisible(strengthRow('Seated Cable Row'));
      await settle(tester);

      final Finder row = find.bySemanticsLabel(RegExp('^Seated Cable Row, '));
      expect(
        tester.getSemantics(row),
        matchesSemantics(
          label: tester.getSemantics(row).label,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
      await disposeApp(tester);
    });
  });

  group('the lift chart caption', () {
    testWidgets('quotes a rate per month for a long, steady history',
        (tester) async {
      await pumpProgress(tester);
      await tapInPage(tester, strengthRow('Barbell Bench Press'));

      // Twelve weekly sessions, 2 kg heavier each week for five reps.
      expect(
        inLiftCard(find.textContaining('/month · 12 sessions')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });

    testWidgets('does not for two sessions three days apart', (tester) async {
      await pumpProgress(tester);
      await tapInPage(tester, strengthRow('Test Press'));
      expect(chartShows('Test Press'), findsOneWidget);

      // 30 kg then 32.5 kg for five reps, three days apart, is close to
      // +30 kg a month as a rate. It says where the estimate started.
      expect(inLiftCard(find.textContaining('/month')), findsNothing);
      expect(
        inLiftCard(find.text('From 35 kg over 2 sessions in this period')),
        findsOneWidget,
      );
      await disposeApp(tester);
    });
  });

  group('an insight', () {
    Finder insight(String containing) => find.descendant(
          of: find.byType(InsightsSection),
          matching: find.textContaining(containing),
        );

    testWidgets('about a lift opens the Strength chapter', (tester) async {
      await pumpProgress(tester);
      expect(activeChapter(tester), isNull);

      await tapInPage(tester, insight(' is up '));
      expect(controllerOf(tester).offset, greaterThan(0));
      expect(activeChapter(tester), 'strength');
      await disposeApp(tester);
    });

    testWidgets('about a neglected group opens the muscle-group card',
        (tester) async {
      await pumpProgress(tester);

      await tapInPage(tester, insight('Legs: far less volume than before'));
      // Not the balance card, which says nothing about one group.
      expect(activeChapter(tester), 'volume');
      expect(
        tester.getTopLeft(find.text('Volume by muscle group')).dy,
        lessThan(400),
      );
      await disposeApp(tester);
    });

    testWidgets(
        'about push and pull out of band names the sides and opens the '
        'balance card', (tester) async {
      // Eight more press sessions: 22 push sets (bench and press) to 12
      // pull (row), 1.83 against a 1.33 ceiling. The base data is 14 to
      // 12, inside the band, which is why no other test sees this insight.
      final WorkoutDao workouts = WorkoutDao(database);
      final DateTime now = DateTime.now();
      for (int i = 0; i < 8; i++) {
        final String id = 'extra$i';
        final DateTime at = now.subtract(Duration(days: 2 + i * 3, hours: 3));
        await workouts.insertWorkout(
          WorkoutsTableCompanion.insert(
            id: id,
            startedAt: at,
            endedAt: Value(at.add(const Duration(minutes: 45))),
            totalVolumeKg: const Value(150),
          ),
          [
            WorkoutExercisesTableCompanion.insert(
              id: '${id}_press',
              workoutId: id,
              exerciseId: 'press',
              orderIndex: 0,
            ),
          ],
          [
            WorkoutSetsTableCompanion.insert(
              id: '${id}_press_s',
              workoutExerciseId: '${id}_press',
              setIndex: 0,
              weightKg: 30,
              reps: 5,
              isCompleted: const Value(true),
            ),
          ],
        );
      }
      await pumpProgress(tester);

      expect(insight('More pushing than pulling'), findsOneWidget);
      expect(insight('22 sets to 12'), findsOneWidget);

      await tapInPage(tester, insight('More pushing than pulling'));
      expect(activeChapter(tester), 'volume');
      expect(
        tester.getTopLeft(find.text('Training balance')).dy,
        lessThan(400),
      );
      await disposeApp(tester);
    });

    testWidgets('is a button to a screen reader', (tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pumpProgress(tester);

      final Finder tile =
          find.bySemanticsLabel(RegExp('^Legs: far less volume than before'));
      expect(
        tester.getSemantics(tile),
        matchesSemantics(
          label: tester.getSemantics(tile).label,
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
      await disposeApp(tester);
    });
  });
}
