import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/program_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/database/database_providers.dart';
import 'package:ironyx/core/database/tables/workouts.dart';
import 'package:ironyx/core/router/routes.dart';
import 'package:ironyx/features/programs/presentation/program_editor_page.dart';
import 'package:ironyx/features/tracker/domain/active_workout_notifier.dart';
import 'package:ironyx/features/tracker/domain/workout_draft.dart';
import 'package:ironyx/features/tracker/presentation/active_workout_page.dart';
import 'package:ironyx/features/tracker/presentation/widgets/rest_timer_bar.dart';

import '../helpers/pump_app.dart';
import '../helpers/stub_seeders.dart';

/// The Workouts tab review of 2026-12-17, through the real screens.
void main() {
  late AppDatabase db;
  const List<String> lifts = <String>[
    'bench',
    'plank',
    'row',
    'squat',
    'curl',
    'dip',
    'press',
  ];

  setUp(() async {
    db = AppDatabase.forTesting();
    for (final String id in lifts) {
      await db.into(db.exercisesTable).insert(
            ExercisesTableCompanion.insert(
              id: id,
              slug: id,
              name: id.toUpperCase(),
              category: 'strength',
              difficulty: 'beginner',
              movementPattern: 'other',
              seedVersion: 1,
              isTimeBased: Value(id == 'plank'),
            ),
          );
    }
  });

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    await db.close();
  }

  Future<void> boot(WidgetTester tester, {String lang = 'en'}) async {
    await pumpApp(
      tester,
      initialLocation: Routes.tracker,
      overrides: [appDatabaseProvider.overrideWithValue(db), ...stubSeeders()],
      prefs: <String, Object>{
        'exercise_seed_version': 999999,
        'program_seed_version': 999999,
        'app_locale': lang,
      },
      awaitDatabase: true,
    );
    await tester.pumpAndSettle();
  }

  Future<void> settleDb(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  Future<void> push(WidgetTester tester, String route, [String? id]) async {
    unawaited(
      GoRouter.of(tester.element(find.byType(Scaffold).first)).pushNamed(
        route,
        pathParameters: <String, String>{if (id != null) 'id': id},
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> live(
    WidgetTester tester, {
    List<String> ids = const <String>['bench'],
    int sets = 1,
  }) async {
    await containerOf(tester)
        .read(activeWorkoutProvider.notifier)
        .startFromTemplate(<TemplateExerciseInput>[
      for (final String id in ids)
        TemplateExerciseInput(
          exerciseId: id,
          name: id.toUpperCase(),
          targetSets: sets,
          isTimeBased: id == 'plank',
        ),
    ]);
    await push(tester, Routes.activeWorkoutName);
  }

  DraftSet firstSet(WidgetTester tester) => containerOf(tester)
      .read(activeWorkoutProvider)!
      .exercises
      .first
      .sets
      .first;

  Future<void> saved(
    String id, {
    List<String> exercises = const <String>['bench'],
    double kg = 60,
    int reps = 5,
    int? seconds,
    String? note,
    int? durationSeconds = 1800,
    bool withEffort = false,
  }) {
    final DateTime start = DateTime.now().subtract(const Duration(days: 1));
    return WorkoutDao(db).insertWorkout(
      WorkoutsTableCompanion.insert(
        id: id,
        startedAt: start,
        endedAt: Value(start.add(const Duration(minutes: 30))),
        totalVolumeKg: Value(kg * reps * exercises.length),
        durationSeconds: Value(durationSeconds),
        note: Value(note),
      ),
      [
        for (final (int i, String e) in exercises.indexed)
          WorkoutExercisesTableCompanion.insert(
            id: '$id$e',
            workoutId: id,
            exerciseId: e,
            orderIndex: i,
          ),
      ],
      [
        for (final String e in exercises)
          WorkoutSetsTableCompanion.insert(
            id: '$id${e}s',
            workoutExerciseId: '$id$e',
            setIndex: 0,
            weightKg: kg,
            reps: reps,
            durationSeconds: Value(seconds),
            rpeTimes10: Value(withEffort ? 85 : null),
            restSeconds: Value(withEffort ? 90 : null),
            isCompleted: const Value(true),
          ),
      ],
    );
  }

  Future<void> program(String id, String name) => ProgramDao(db).insertProgram(
        ProgramsTableCompanion.insert(
          id: id,
          name: name,
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
        ),
        [
          ProgramDayInsert(
            id: '${id}d',
            dayName: 'Heavy',
            orderIndex: 0,
            template: TemplatesTableCompanion.insert(
              id: '${id}t',
              name: '${id}t',
              createdAt: DateTime.utc(2026),
              updatedAt: DateTime.utc(2026),
            ),
            exercises: [
              TemplateExercisesTableCompanion.insert(
                id: '${id}x',
                templateId: '${id}t',
                exerciseId: 'bench',
                orderIndex: 0,
                targetSets: 3,
                targetReps: const Value('8-12'),
              ),
            ],
          ),
        ],
      );

  final Finder fields = find.byType(TextField);
  String textOf(WidgetTester tester, int field) =>
      tester.widget<TextField>(fields.at(field)).controller!.text;

  group('what a set row shows is what is stored', () {
    testWidgets('clearing a field clears the value', (tester) async {
      await boot(tester);
      await live(tester);
      await tester.enterText(fields.at(0), '80');
      await tester.enterText(fields.at(1), '8');
      await tester.pump(const Duration(seconds: 1));
      expect(firstSet(tester).weightKg, 80);

      await tester.enterText(fields.at(0), '');
      await tester.enterText(fields.at(1), '');
      await tester.pump(const Duration(seconds: 1));
      expect(firstSet(tester).weightKg, 0);
      expect(firstSet(tester).reps, 0);
      await end(tester);
    });

    testWidgets('a number past the limit cannot be typed', (tester) async {
      await boot(tester);
      await live(tester);
      await tester.enterText(fields.at(1), '15');
      await tester.enterText(fields.at(1), '150');
      await tester.enterText(fields.at(0), '1000');
      await tester.enterText(fields.at(0), '1000.5');
      await tester.pump(const Duration(seconds: 1));
      expect(textOf(tester, 1), '15');
      expect(firstSet(tester).reps, 15);
      expect(textOf(tester, 0), '1000');
      expect(firstSet(tester).weightKg, 1000);
      await end(tester);
    });

    testWidgets('text that is no number gives way to the stored value',
        (tester) async {
      await boot(tester);
      await live(tester);
      await tester.enterText(fields.at(0), '8.5');
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(fields.at(0), '8.5.5');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(textOf(tester, 0), '8.5');
      expect(firstSet(tester).weightKg, 8.5);
      await end(tester);
    });
  });

  group('ticking a set', () {
    Finder tick() => find.bySemanticsLabel('Set 1 complete');

    testWidgets('an empty one asks for the reps instead', (tester) async {
      await boot(tester);
      await live(tester);
      await tester.tap(tick());
      await tester.pumpAndSettle();
      expect(firstSet(tester).isCompleted, isFalse);
      expect(find.text('Enter the reps, then tick the set.'), findsOneWidget);
      expect(
          tester.widget<TextField>(fields.at(1)).focusNode!.hasFocus, isTrue);

      // Typed and ticked at once, inside the input debounce.
      await tester.enterText(fields.at(1), '8');
      await tester.tap(tick());
      await tester.pumpAndSettle();
      expect(firstSet(tester).isCompleted, isTrue);
      expect(firstSet(tester).reps, 8);
      await end(tester);
    });

    testWidgets('a timed one asks for the seconds', (tester) async {
      await boot(tester);
      await live(tester, ids: const <String>['plank']);
      await tester.tap(tick());
      await tester.pumpAndSettle();
      expect(
        find.text('Enter the seconds, then tick the set.'),
        findsOneWidget,
      );
      await end(tester);
    });

    testWidgets('one whose reps are cleared is unticked on leaving the row',
        (tester) async {
      await boot(tester);
      await live(tester);
      await tester.enterText(fields.at(1), '8');
      await tester.tap(tick());
      await tester.pumpAndSettle();
      await tester.showKeyboard(fields.at(1));
      await tester.enterText(fields.at(1), '');
      await tester.pump(const Duration(seconds: 1));
      expect(firstSet(tester).isCompleted, isTrue,
          reason: 'still being retyped');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(firstSet(tester).isCompleted, isFalse);
      await end(tester);
    });

    testWidgets('a menu does not bring the keyboard back when it closes',
        (tester) async {
      await boot(tester);
      await live(tester);
      await tester.showKeyboard(fields.at(0));
      await tester.enterText(fields.at(0), '40');
      await tester.tap(find.byTooltip('Set 1 options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as warm-up'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      expect(firstSet(tester).isWarmup, isTrue);
      expect(firstSet(tester).weightKg, 40, reason: 'typed just before');
      await end(tester);
    });

    testWidgets('a warm-up is marked from the menu and left out of volume',
        (tester) async {
      await boot(tester);
      await live(tester);
      await tester.enterText(fields.at(0), '40');
      await tester.enterText(fields.at(1), '10');
      await tester.tap(tick());
      await tester.pumpAndSettle();
      expect(find.text('400 kg'), findsOneWidget);

      await tester.tap(find.byTooltip('Set 1 options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as warm-up'));
      await tester.pumpAndSettle();
      expect(firstSet(tester).isWarmup, isTrue);
      expect(find.text('W'), findsOneWidget);
      expect(find.text('400 kg'), findsNothing);

      await tester.tap(find.byTooltip('Set 1 options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not a warm-up'));
      await tester.pumpAndSettle();
      expect(firstSet(tester).isWarmup, isFalse);
      await end(tester);
    });
  });

  group('Finish', () {
    Future<List<WorkoutsTableData>> workouts() =>
        db.select(db.workoutsTable).get();

    testWidgets('with nothing done saves nothing and says what to do',
        (tester) async {
      await boot(tester);
      await live(tester, sets: 3);
      await tester.tap(find.text('Finish workout'));
      await tester.pumpAndSettle();
      expect(find.text('No sets done yet'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveWorkoutPage), findsOneWidget);
      expect(await workouts(), isEmpty);
      await end(tester);
    });

    testWidgets('asks about sets filled in but not ticked', (tester) async {
      await boot(tester);
      await live(tester, sets: 2);
      await tester.enterText(fields.at(0), '80');
      await tester.enterText(fields.at(1), '8');
      await tester.tap(find.text('Finish workout'));
      await tester.pumpAndSettle();
      expect(find.text("1 set isn't ticked"), findsOneWidget);
      // Nothing is ticked, so there is nothing to finish without it.
      expect(find.text('Finish without them'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await workouts(), isEmpty);

      await tester.tap(find.text('Finish workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tick and finish'));
      await tester.pumpAndSettle();
      expect((await workouts()).single.totalVolumeKg, 640);
      await end(tester);
    });

    testWidgets('can leave the unticked ones out', (tester) async {
      await boot(tester);
      await live(tester, sets: 2);
      await tester.enterText(fields.at(0), '80');
      await tester.enterText(fields.at(1), '8');
      await tester.tap(find.bySemanticsLabel('Set 1 complete'));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(3), '5');
      await tester.tap(find.text('Finish workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Finish without them'));
      await tester.pumpAndSettle();
      expect((await workouts()).single.totalVolumeKg, 640);
      await end(tester);
    });
  });

  testWidgets('the rest stays in view while the list scrolls', (tester) async {
    await boot(tester);
    await live(tester, ids: lifts, sets: 5);
    expect(find.byTooltip('Pause rest'), findsNothing);
    await tester.tap(find.text('Rest · 01:00').first);
    await tester.pump();
    final Finder bar = find.byType(RestTimerBar);
    final double top = tester.getTopLeft(bar).dy;

    await tester.drag(
        find.byType(CustomScrollView).last, const Offset(0, -2500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byTooltip('Pause rest').hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(bar).dy, top);

    await tester.tap(find.byTooltip('15 seconds more'));
    await tester.pump();
    expect(find.textContaining('Rest · 01:15'), findsWidgets);

    await tester.tap(find.byTooltip('Stop rest'));
    await tester.pump();
    expect(find.byTooltip('Pause rest'), findsNothing);
    await end(tester);
  });

  testWidgets("a program's rep target is shown while training", (tester) async {
    await program('p', 'Push');
    await boot(tester);
    await tester.tap(find.text('Push'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Target reps: 8-12'), findsOneWidget);
    await end(tester);
  });

  group('the workout page', () {
    testWidgets('a plank shows its time, with its effort and rest',
        (tester) async {
      await saved(
        'w',
        exercises: const <String>['plank'],
        kg: 0,
        reps: 0,
        seconds: 60,
        withEffort: true,
      );
      await boot(tester);
      await push(tester, Routes.workoutDetailName, 'w');
      expect(find.text('01:00'), findsOneWidget);
      expect(find.text('RPE 8.5 · rest 01:30'), findsOneWidget);
      expect(find.textContaining('0 kg'), findsNothing);
      expect(find.text('SETS'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Set 1, 01:00, completed, RPE 8.5 · rest 01:30'),
        findsOneWidget,
      );
      await end(tester);
    });

    testWidgets('shows an edit made without pressing Done', (tester) async {
      await saved('w');
      await boot(tester);
      await push(tester, Routes.workoutDetailName, 'w');
      await tester.tap(find.byTooltip('Edit workout'));
      await tester.pumpAndSettle();
      await tester.enterText(fields.at(1), '9');
      await tester.pump(const Duration(seconds: 2));
      await tester.pageBack();
      await settleDb(tester);
      expect(find.textContaining('×\u00A09'), findsNWidgets(2),
          reason: 'the top set and the set itself');
      expect(find.textContaining('×\u00A05'), findsNothing);
      await end(tester);
    });

    testWidgets('a deleted workout leaves without "not found"', (tester) async {
      await saved('w');
      await boot(tester);
      await push(tester, Routes.workoutDetailName, 'w');
      await tester.tap(find.byTooltip('Delete workout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.text('Workout not found'), findsNothing);
      }
      await settleDb(tester);
      expect(find.text('No workouts yet'), findsOneWidget);
      await end(tester);
    });
  });

  group('editing a saved workout', () {
    testWidgets('a removed exercise can be brought back', (tester) async {
      await saved('w', exercises: const <String>['bench', 'row']);
      await boot(tester);
      await push(tester, Routes.workoutEditName, 'w');
      await tester.tap(find.byTooltip('BENCH options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove BENCH'));
      await tester.pump(const Duration(seconds: 2));
      expect(await db.select(db.workoutExercisesTable).get(), hasLength(1),
          reason: 'already written');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(seconds: 2));
      final List<WorkoutExercisesTableData> rows =
          await db.select(db.workoutExercisesTable).get();
      expect(rows, hasLength(2));
      expect(
        rows.singleWhere((r) => r.exerciseId == 'bench').orderIndex,
        0,
      );
      await end(tester);
    });

    testWidgets('the Undo does not outlive the page', (tester) async {
      await saved('w', exercises: const <String>['bench', 'row']);
      await boot(tester);
      await push(tester, Routes.workoutEditName, 'w');
      await tester.tap(find.byTooltip('BENCH options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove BENCH'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      await end(tester);
    });

    testWidgets('there is no rest button', (tester) async {
      await saved('w');
      await boot(tester);
      await push(tester, Routes.workoutEditName, 'w');
      expect(find.textContaining('Rest ·'), findsNothing);
      await end(tester);
    });

    testWidgets('its length is corrected in minutes, within bounds',
        (tester) async {
      await saved('w');
      await boot(tester);
      await push(tester, Routes.workoutEditName, 'w');
      await tester.tap(find.text('30m'));
      await tester.pumpAndSettle();
      final Finder field = find.widgetWithText(TextField, 'Duration (minutes)');
      for (final String wrong in <String>['0', '361']) {
        await tester.enterText(field, wrong);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(
          find.text('Enter 1 to 360 minutes, or leave it empty'),
          findsOneWidget,
          reason: wrong,
        );
      }
      await tester.enterText(field, '75');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('1h 15m'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      final WorkoutsTableData row =
          await db.select(db.workoutsTable).getSingle();
      expect(row.durationSeconds, 75 * 60);
      await end(tester);
    });

    testWidgets('the date picker uses Western digits in Arabic',
        (tester) async {
      await saved('w');
      await boot(tester, lang: 'ar');
      await push(tester, Routes.workoutEditName, 'w');
      await tester.tap(find.text('وقت البدء'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      final Iterable<String> texts = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(DatePickerDialog),
              matching: find.byType(Text),
            ),
          )
          .map((Text t) => t.data ?? '');
      expect(texts.where((String t) => t.contains(RegExp('[٠-٩]'))), isEmpty);
      expect(texts.where((String t) => t.contains('20')), isNotEmpty);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      await end(tester);
    });

    testWidgets('its start opens a date, then a time', (tester) async {
      await saved('w');
      await boot(tester);
      await push(tester, Routes.workoutEditName, 'w');
      await tester.tap(find.text('Started'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await end(tester);
    });
  });

  group('history', () {
    testWidgets('an imported workout shows no time or length it never had',
        (tester) async {
      await saved('w', note: kImportedWorkoutNote, durationSeconds: 3600);
      await boot(tester);
      expect(find.text('Imported'), findsOneWidget);
      expect(find.textContaining('1h'), findsNothing);
      await push(tester, Routes.workoutDetailName, 'w');
      expect(find.textContaining('· Imported'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
      await end(tester);
    });

    testWidgets('a month without weight is counted in sets', (tester) async {
      await saved('w', kg: 0, reps: 12);
      await boot(tester);
      expect(find.text('1 workout · 1 set'), findsOneWidget);
      await end(tester);
    });

    testWidgets('the "+N" pill keeps its plus in front in Arabic',
        (tester) async {
      await saved('w', exercises: lifts);
      await boot(tester, lang: 'ar');
      final Text pill = tester.widget<Text>(
        find.byWidgetPredicate(
          (Widget w) => w is Text && (w.data ?? '').startsWith('+'),
        ),
      );
      expect(pill.textDirection, TextDirection.ltr);
      await end(tester);
    });

    testWidgets('a calendar day is read once, with its month, and opens',
        (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await saved('w');
      await boot(tester);
      await tester.tap(find.byTooltip('Show calendar'));
      await tester.pumpAndSettle();
      final DateTime day = DateTime.now().subtract(const Duration(days: 1));
      if (day.month != DateTime.now().month) {
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
      }
      final Finder cell = find.bySemanticsLabel(
        RegExp('^${day.day} \\w+ ${day.year}, has a workout\$'),
      );
      expect(cell, findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(
        RegExp('^${day.day} \\w+ ${day.year}, has a workout\$'),
      ));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Delete workout'), findsOneWidget);
      handle.dispose();
      await end(tester);
    });
  });

  group('the program editor', () {
    Future<void> openEditor(WidgetTester tester, String name) async {
      await boot(tester);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit program'));
      await tester.pumpAndSettle();
    }

    final Finder nameField = find.widgetWithText(TextField, 'Program name');

    testWidgets('says so when the name is taken', (tester) async {
      await program('a', 'Push');
      await program('b', 'Pull');
      await openEditor(tester, 'Pull');
      await tester.enterText(nameField, 'Push');
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('You already have a program with this name.'),
        findsOneWidget,
      );
      expect(find.byType(ProgramEditorPage), findsOneWidget);
      await end(tester);
    });

    testWidgets('asks before leaving changes it cannot save', (tester) async {
      await program('a', 'Push');
      await openEditor(tester, 'Push');
      await tester.enterText(nameField, 'Renamed');
      await tester.tap(find.text('Add day'));
      await tester.pump(const Duration(seconds: 2));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving?'), findsOneWidget);
      expect(
        find.textContaining('Every day needs at least one exercise.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(ProgramEditorPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.byType(ProgramEditorPage), findsNothing);
      expect(await ProgramDao(db).allProgramNames(), <String>{'Push'});
      await end(tester);
    });

    testWidgets('saves what it can on the way out, and the page shows it',
        (tester) async {
      await program('a', 'Push');
      await openEditor(tester, 'Push');
      await tester.enterText(nameField, 'Renamed');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ProgramEditorPage), findsNothing);
      expect(find.text('Renamed'), findsOneWidget);
      await end(tester);
    });

    testWidgets('leaves an untouched new program without asking',
        (tester) async {
      await boot(tester);
      await tester.tap(find.widgetWithText(TextButton, 'New'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(ProgramEditorPage), findsNothing);
      await end(tester);
    });
  });
}
