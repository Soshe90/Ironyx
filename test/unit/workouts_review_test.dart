import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/program_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/database/tables/workouts.dart';
import 'package:ironyx/core/formatters/unit_formatters.dart';
import 'package:ironyx/core/l10n/l10n_provider.dart';
import 'package:ironyx/core/providers.dart';
import 'package:ironyx/core/services/clock.dart';
import 'package:ironyx/core/services/haptics_service.dart';
import 'package:ironyx/core/superset_grouping.dart';
import 'package:ironyx/features/programs/domain/program_catalogue_ar.dart';
import 'package:ironyx/features/programs/domain/program_catalogue_l10n.dart';
import 'package:ironyx/features/programs/domain/program_editor_controller.dart';
import 'package:ironyx/features/tracker/domain/active_workout_notifier.dart';
import 'package:ironyx/features/tracker/domain/edit_workout_notifier.dart';
import 'package:ironyx/features/tracker/domain/history_grouping.dart';
import 'package:ironyx/features/tracker/domain/rest_countdown.dart';
import 'package:ironyx/features/tracker/domain/workout_draft.dart';
import 'package:ironyx/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The rules behind the Workouts tab review of 2026-12-17.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late AppLocalizations en;
  late AppLocalizations ar;
  DateTime now = DateTime(2026, 12, 17, 18);
  final _Haptics haptics = _Haptics();

  setUp(() async {
    db = AppDatabase.forTesting();
    en = await AppLocalizations.delegate.load(const Locale('en'));
    ar = await AppLocalizations.delegate.load(const Locale('ar'));
    now = DateTime(2026, 12, 17, 18);
    haptics.heavies = 0;
    for (final String id in <String>['bench', 'row']) {
      await db.into(db.exercisesTable).insert(
            ExercisesTableCompanion.insert(
              id: id,
              slug: id,
              name: id,
              category: 'strength',
              difficulty: 'beginner',
              movementPattern: 'other',
              seedVersion: 1,
            ),
          );
    }
  });
  tearDown(() => db.close());

  Future<ProviderContainer> container({
    AppLocalizations? l10n,
    Map<String, Object> prefs = const <String, Object>{},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final SharedPreferences store = await SharedPreferences.getInstance();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(store),
        clockProvider.overrideWithValue(() => now),
        hapticsServiceProvider.overrideWithValue(haptics),
        appLocalizationsProvider.overrideWith((ref) async => l10n ?? en),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> insertWorkout({
    String? note,
    int? durationSeconds = 1800,
  }) {
    final DateTime start = DateTime(2026, 12, 10, 9);
    return WorkoutDao(db).insertWorkout(
      WorkoutsTableCompanion.insert(
        id: 'w',
        startedAt: start,
        endedAt: Value(start.add(const Duration(minutes: 30))),
        durationSeconds: Value(durationSeconds),
        note: Value(note),
      ),
      [
        WorkoutExercisesTableCompanion.insert(
          id: 'e',
          workoutId: 'w',
          exerciseId: 'bench',
          orderIndex: 0,
        ),
      ],
      [
        WorkoutSetsTableCompanion.insert(
          id: 's',
          workoutExerciseId: 'e',
          setIndex: 0,
          weightKg: 60,
          reps: 5,
          isCompleted: const Value(true),
        ),
      ],
    );
  }

  group('what a set held', () {
    String work(double kg, int reps, int? seconds, [AppLocalizations? l10n]) =>
        UnitFormatters.setWork(
          kg: kg,
          reps: reps,
          durationSeconds: seconds,
          unit: WeightUnit.kg,
          l10n: l10n ?? en,
        ).replaceAll('\u00A0', ' ');

    test('names only what was done', () {
      expect(work(60, 8, null), '60 kg × 8');
      expect(work(0, 8, null), '8 reps');
      expect(work(0, 1, null), '1 rep');
      expect(work(0, 0, 60), '01:00');
      expect(work(10, 0, 90), '10 kg × 01:30');
      expect(work(0, 0, null), '—');
      expect(work(0, 0, 0), '—');
      // Assisted work, from an import.
      expect(work(-20, 6, null), '-20 kg × 6');
    });

    test('in Arabic, with its plurals and no stray direction', () {
      expect(work(0, 2, null, ar), 'تكراران');
      expect(work(0, 8, null, ar), '8 تكرارات');
      expect(work(10, 0, 90, ar), '\u206610 kg × 01:30\u2069');
    });
  });

  test('a superset of one is not labelled; a pair is', () {
    expect(supersetLabels(<String?>['g']), <String?>[null]);
    expect(supersetLabels(<String?>['g', null, 'g']), <String?>[
      null,
      null,
      null,
    ]);
    expect(supersetLabels(<String?>['g', 'g', null]), <String?>[
      'A',
      'B',
      null,
    ]);
  });

  test('a month counts the sets of its workouts', () {
    Workout workout(String id, int day) => Workout(
          id: id,
          startedAt: DateTime(2026, 12, day),
          totalVolumeKg: 0,
          schemaVersion: 1,
        );
    final MonthEntry month = groupHistoryByMonth(
      <Workout>[workout('a', 9), workout('b', 2)],
      setCounts: <String, int>{'a': 4, 'b': 3, 'other': 9},
    ).first as MonthEntry;
    expect(month.setCount, 7);
  });

  group('an open workout', () {
    test('carries the rep target, also across a restart', () async {
      final ProviderContainer c = await container();
      await c.read(activeWorkoutProvider.notifier).startFromTemplate(const [
        TemplateExerciseInput(
          exerciseId: 'bench',
          name: 'Bench',
          targetSets: 3,
          targetReps: '8-12',
        ),
      ]);
      c.invalidate(activeWorkoutProvider);
      expect(
        c.read(activeWorkoutProvider)!.exercises.single.targetReps,
        '8-12',
      );
    });

    test('a removed exercise comes back in its place, once', () async {
      final ProviderContainer c = await container();
      final ActiveWorkoutNotifier n = c.read(activeWorkoutProvider.notifier);
      await n.startFromTemplate(const [
        TemplateExerciseInput(
          exerciseId: 'bench',
          name: 'A',
          targetSets: 2,
          supersetGroupId: 'g',
        ),
        TemplateExerciseInput(
          exerciseId: 'row',
          name: 'B',
          targetSets: 2,
          supersetGroupId: 'g',
        ),
      ]);
      final List<DraftExercise> before =
          c.read(activeWorkoutProvider)!.exercises;

      await n.removeExercise(before.first.id);
      await n.restoreExercise(before.first, 0);
      await n.restoreExercise(before.first, 0);
      expect(c.read(activeWorkoutProvider)!.exercises, before);

      // Past the end of a list that has become shorter.
      await n.removeExercise(before[1].id);
      await n.restoreExercise(before[1], 7);
      expect(c.read(activeWorkoutProvider)!.exercises, before);

      // Nothing to put it back into.
      await n.discard();
      await n.restoreExercise(before.first, 0);
      expect(c.read(activeWorkoutProvider), isNull);
    });
  });

  group('editing a saved workout', () {
    Future<(ProviderContainer, EditWorkoutNotifier)> open() async {
      final ProviderContainer c = await container();
      c.listen(editWorkoutProvider('w'), (_, __) {});
      await c.read(editWorkoutProvider('w').future);
      return (c, c.read(editWorkoutProvider('w').notifier));
    }

    Future<WorkoutsTableData> row() => db.select(db.workoutsTable).getSingle();

    test('corrects its start and length together', () async {
      await insertWorkout();
      final (_, EditWorkoutNotifier n) = await open();
      n
        ..setStartedAt(DateTime(2026, 12, 9, 7, 15))
        ..setDuration(const Duration(minutes: 50));
      await n.save();

      final WorkoutsTableData saved = await row();
      expect(saved.startedAt, DateTime(2026, 12, 9, 7, 15));
      expect(saved.durationSeconds, 3000);
      expect(saved.endedAt, DateTime(2026, 12, 9, 8, 5));
    });

    test('with no duration it is still a finished workout', () async {
      await insertWorkout();
      final (_, EditWorkoutNotifier n) = await open();
      n.setDuration(null);
      await n.save();
      expect((await row()).durationSeconds, isNull);
      expect((await row()).endedAt, isNotNull);
    });

    test('leaves the times alone when only a set changed', () async {
      await insertWorkout(durationSeconds: 7);
      final (_, EditWorkoutNotifier n) = await open();
      await n.updateSet('e', 's', reps: 9);
      await n.save();
      expect((await row()).durationSeconds, 7);
      expect((await row()).endedAt, DateTime(2026, 12, 10, 9, 30));
    });

    test('a time given to an imported workout is a recorded one', () async {
      await insertWorkout(note: kImportedWorkoutNote, durationSeconds: 3600);
      final (_, EditWorkoutNotifier n) = await open();
      await n.updateSet('e', 's', reps: 9);
      await n.save();
      expect((await row()).note, kImportedWorkoutNote,
          reason: 'a set says nothing about the time');

      n.setStartedAt(DateTime(2026, 12, 10, 20));
      await n.save();
      expect((await row()).note, isNull);
      expect((await row()).startedAt, DateTime(2026, 12, 10, 20));
    });

    test('an hour typed for an imported workout is shown', () async {
      await insertWorkout(note: kImportedWorkoutNote, durationSeconds: 3600);
      final (_, EditWorkoutNotifier n) = await open();
      n.setDuration(const Duration(hours: 1));
      await n.save();
      final Workout w = (await WorkoutDao(db).watchAll().first).single;
      expect(w.durationSeconds, 3600);
      expect(w.hasRecordedTime, isFalse, reason: 'still only a date');
    });

    test('the open page follows an edit that saved itself', () async {
      await insertWorkout();
      final (ProviderContainer c, EditWorkoutNotifier n) = await open();
      final List<int> seen = <int>[];
      c.listen(workoutDetailProvider('w'), (_, next) {
        final WorkoutWithDetails? details = next.value;
        if (details != null) seen.add(details.setsByExercise['e']!.single.reps);
      });
      await c.read(workoutDetailProvider('w').future);
      await n.updateSet('e', 's', reps: 9);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(seen.first, 5);
      expect(seen.last, 9);
    });

    test('an auto-save that fails is tried again by save()', () async {
      await insertWorkout();
      final (_, EditWorkoutNotifier n) = await open();
      await n.addExercise(exerciseId: 'gone', name: 'Not in the library');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(await db.select(db.workoutExercisesTable).get(), hasLength(1),
          reason: 'the write was refused whole');
      await expectLater(n.save(), throwsA(anything));
    });
  });

  test('an imported workout shows no time it does not have', () async {
    await insertWorkout(note: kImportedWorkoutNote, durationSeconds: 3600);
    final Workout w = (await WorkoutDao(db).watchAll().first).single;
    expect(w.hasRecordedTime, isFalse);
    expect(w.durationSeconds, isNull);
  });

  group('rest countdown', () {
    Future<(ProviderContainer, RestCountdownController)> rest([
      Map<String, Object> prefs = const <String, Object>{},
    ]) async {
      final ProviderContainer c = await container(prefs: prefs);
      c.listen(restCountdownControllerProvider, (_, __) {});
      return (c, c.read(restCountdownControllerProvider.notifier));
    }

    Future<void> tick() =>
        Future<void>.delayed(const Duration(milliseconds: 300));

    test('runs down, vibrates when over, and can be closed', () async {
      final (ProviderContainer c, RestCountdownController r) = await rest();
      r.start();
      expect(c.read(restCountdownControllerProvider), (
        seconds: 60,
        running: true,
      ));
      now = now.add(const Duration(seconds: 20));
      await tick();
      expect(c.read(restCountdownControllerProvider)!.seconds, 40);
      // Long past the end, as after the app was in the background.
      now = now.add(const Duration(minutes: 5));
      await tick();
      await tick();
      expect(c.read(restCountdownControllerProvider), (
        seconds: 0,
        running: false,
      ));
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(haptics.heavies, 3, reason: 'one alarm of three beats');
      r.resume();
      expect(c.read(restCountdownControllerProvider)!.running, isFalse);
      r.stop();
      expect(c.read(restCountdownControllerProvider), isNull);
    });

    test('closing it stops the vibration', () async {
      final (_, RestCountdownController r) = await rest();
      r.start();
      now = now.add(const Duration(minutes: 2));
      await tick();
      r.stop();
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(haptics.heavies, 1);
    });

    test('a paused rest keeps its time', () async {
      final (ProviderContainer c, RestCountdownController r) = await rest();
      r
        ..start()
        ..pause();
      now = now.add(const Duration(minutes: 3));
      await tick();
      expect(c.read(restCountdownControllerProvider)!.seconds, 60);
      r.resume();
      await tick();
      expect(c.read(restCountdownControllerProvider)!.seconds, 60);
      r.stop();
    });

    test('a changed length is kept for the next rest, within bounds', () async {
      final (ProviderContainer c, RestCountdownController r) = await rest();
      r
        ..start()
        ..adjust(15);
      expect(c.read(restCountdownControllerProvider)!.seconds, 75);
      expect(r.restSeconds, 75);
      for (int i = 0; i < 60; i++) {
        r.adjust(15);
      }
      expect(r.restSeconds, 600);
      r
        ..stop()
        ..adjust(15);
      expect(c.read(restCountdownControllerProvider), isNull);
    });

    test('cannot be shortened to nothing', () async {
      final (ProviderContainer c, RestCountdownController r) =
          await rest(<String, Object>{'workout_rest_seconds': 15});
      r
        ..start()
        ..adjust(-15);
      expect(c.read(restCountdownControllerProvider)!.seconds, 15);
      expect(r.restSeconds, 15);
      r.stop();
    });

    test('is silent with haptics off', () async {
      final (_, RestCountdownController r) =
          await rest(<String, Object>{'timer_haptics_enabled': false});
      r.start();
      now = now.add(const Duration(minutes: 2));
      await tick();
      expect(haptics.heavies, 0);
      r.stop();
    });
  });

  group('programs', () {
    Future<void> insertProgram(String id, String name, {String? day}) {
      final DateTime at = DateTime.utc(2026);
      final bool builtIn = kProgramNamesAr.containsKey(id);
      return ProgramDao(db).insertProgram(
        ProgramsTableCompanion.insert(
          id: id,
          name: name,
          description: Value(
            builtIn ? builtInProgramDescription('fullBody', 3) : null,
          ),
          splitType: Value(builtIn ? 'fullBody' : 'custom'),
          createdAt: at,
          updatedAt: at,
          isBuiltIn: Value(builtIn),
        ),
        [
          ProgramDayInsert(
            id: '${id}_d',
            dayName: day ?? 'Workout A',
            orderIndex: 0,
            template: TemplatesTableCompanion.insert(
              id: '${id}_t',
              name: '${id}_t',
              createdAt: at,
              updatedAt: at,
            ),
            exercises: [
              TemplateExercisesTableCompanion.insert(
                id: '${id}_x',
                templateId: '${id}_t',
                exerciseId: 'bench',
                orderIndex: 0,
                targetSets: 3,
              ),
            ],
          ),
        ],
      );
    }

    Future<ProgramEditorController> edit(
      String? id, {
      AppLocalizations? l10n,
    }) async {
      final ProviderContainer c = await container(l10n: l10n);
      c.listen(programEditorControllerProvider(id), (_, __) {});
      await c.read(programEditorControllerProvider(id).future);
      return c.read(programEditorControllerProvider(id).notifier);
    }

    test('the seeded names are the ones the seeder stores', () {
      expect(kSeededProgramNames.keys, kProgramNamesAr.keys);
      expect(kSeededProgramDayNames.keys, kProgramDayNamesAr.keys);
      expect(
        kSeededProgramDayNames.values.toSet(),
        hasLength(kSeededProgramDayNames.length),
        reason: 'days are found by name after an edit',
      );
    });

    test('a built-in edited in Arabic keeps both languages', () async {
      await insertProgram('builtin_full_body', 'Full Body');
      final ProgramEditorController n =
          await edit('builtin_full_body', l10n: ar);
      final draft = n.state.value!;
      expect(draft.name, 'الجسم بالكامل');
      expect(draft.days.single.dayName, 'التمرين أ');
      n.setExerciseTargetSets(
        draft.days.single.id,
        draft.days.single.exercises.single.id,
        5,
      );
      await n.save();

      final ProgramDetail saved =
          (await ProgramDao(db).getDetail('builtin_full_body'))!;
      expect(saved.program.name, 'Full Body');
      expect(saved.program.description, 'Full body · 3 days/week');
      expect(saved.days.single.dayName, 'Workout A');
      expect(saved.program.shownName(ar), 'الجسم بالكامل');
      expect(saved.days.single.shownDayName(ar), 'التمرين أ');
      expect(saved.days.single.shownDayName(en), 'Workout A');
    });

    test('a name, day or description the user typed is shown as typed',
        () async {
      await insertProgram('builtin_full_body', 'Full Body');
      final ProgramEditorController n =
          await edit('builtin_full_body', l10n: ar);
      n
        ..setName('  برنامجي ')
        ..setDescription('وصفي')
        ..renameDay(n.state.value!.days.single.id, 'صدر');
      await n.save();

      final ProgramDetail saved =
          (await ProgramDao(db).getDetail('builtin_full_body'))!;
      expect(saved.program.shownName(ar), 'برنامجي');
      expect(saved.program.shownDescription(ar, 1), 'وصفي');
      expect(saved.days.single.shownDayName(ar), 'صدر');
    });

    test("a user's own day is never translated", () async {
      await insertProgram('mine', 'Mine');
      final ProgramDetail mine = (await ProgramDao(db).getDetail('mine'))!;
      expect(mine.days.single.shownDayName(ar), 'Workout A');
    });

    test('a new day is named in the app language', () async {
      final ProgramEditorController n = await edit(null, l10n: ar);
      n.addDay();
      expect(n.state.value!.days.single.dayName, 'اليوم 1');
    });

    test('a taken name is a problem; its own name is not', () async {
      await insertProgram('a', 'Push');
      await insertProgram('b', 'Pull');
      final ProgramEditorController n = await edit('b');
      expect(await n.problem(), isNull);
      n.setName(' Push ');
      expect(await n.problem(), ProgramSaveProblem.nameTaken);

      // The auto-save leaves it alone, quietly, and it stays unsaved.
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(await ProgramDao(db).allProgramNames(), {'Push', 'Pull'});
      expect(n.hasUnsavedChanges, isTrue);

      n.setName('Pull 2');
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(await ProgramDao(db).allProgramNames(), {'Push', 'Pull 2'});
      expect(n.hasUnsavedChanges, isFalse);
    });

    test('every missing piece is named', () async {
      final ProgramEditorController n = await edit(null);
      expect(n.hasUnsavedChanges, isFalse);
      expect(await n.problem(), ProgramSaveProblem.noName);
      n.setName('New');
      expect(await n.problem(), ProgramSaveProblem.noDays);
      n.addDay();
      expect(await n.problem(), ProgramSaveProblem.emptyDay);
      expect(n.hasUnsavedChanges, isTrue);
    });

    test('two saves at once insert a new program once', () async {
      final ProgramEditorController n = await edit(null);
      n
        ..setName('New')
        ..addDay()
        ..addExercise(
          n.state.value!.days.single.id,
          exerciseId: 'bench',
          name: 'Bench',
        );
      final List<String> ids =
          await Future.wait(<Future<String>>[n.save(), n.save()]);
      expect(ids.toSet(), hasLength(1));
      expect(await db.select(db.programsTable).get(), hasLength(1));
      expect(n.hasUnsavedChanges, isFalse);
    });
  });
}

class _Haptics implements HapticsService {
  int heavies = 0;

  @override
  bool get isSupported => true;

  @override
  Future<void> selection() async {}

  @override
  Future<void> impact() async {}

  @override
  Future<void> heavy() async => heavies++;
}
