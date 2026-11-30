import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/formatters/date_formatters.dart';
import 'package:ironyx/core/formatters/week_start.dart';

void main() {
  late AppDatabase database;
  late WorkoutDao dao;

  setUp(() async {
    database = AppDatabase.forTesting();
    dao = WorkoutDao(database);
    await database.into(database.musclesTable).insert(
          MusclesTableCompanion.insert(
            id: 'chest',
            name: 'chest',
            displayName: 'Chest',
          ),
        );
    await database.into(database.musclesTable).insert(
          MusclesTableCompanion.insert(
            id: 'back',
            name: 'back',
            displayName: 'Back',
          ),
        );
    await database.into(database.exercisesTable).insert(
          ExercisesTableCompanion.insert(
            id: 'push',
            slug: 'push',
            name: 'Push',
            category: 'strength',
            difficulty: 'intermediate',
            movementPattern: 'horizontalPush',
            seedVersion: 1,
          ),
        );
    await database.into(database.exercisesTable).insert(
          ExercisesTableCompanion.insert(
            id: 'pull',
            slug: 'pull',
            name: 'Pull',
            category: 'strength',
            difficulty: 'intermediate',
            movementPattern: 'horizontalPull',
            seedVersion: 1,
          ),
        );
    await database.into(database.exerciseMusclesTable).insert(
          ExerciseMusclesTableCompanion.insert(
            id: 'push_muscle',
            exerciseId: 'push',
            muscleId: 'chest',
            role: 'primary',
          ),
        );
    await database.into(database.exerciseMusclesTable).insert(
          ExerciseMusclesTableCompanion.insert(
            id: 'pull_muscle',
            exerciseId: 'pull',
            muscleId: 'back',
            role: 'primary',
          ),
        );
    await database.into(database.exercisesTable).insert(
          ExercisesTableCompanion.insert(
            id: 'accessory_push',
            slug: 'accessory-push',
            name: 'Tricep Pushdown',
            category: 'strength',
            difficulty: 'beginner',
            movementPattern: 'horizontalPush',
            seedVersion: 17,
          ),
        );
    await database.into(database.exercisesTable).insert(
          ExercisesTableCompanion.insert(
            id: 'accessory_pull',
            slug: 'accessory-pull',
            name: 'Face Pull',
            category: 'strength',
            difficulty: 'beginner',
            movementPattern: 'horizontalPull',
            seedVersion: 17,
          ),
        );
  });

  tearDown(() => database.close());

  Future<void> insertWorkout({
    required String id,
    required DateTime date,
    required String exerciseId,
    required int reps,
    int? rpeTimes10,
    int? restSeconds,
  }) =>
      dao.insertWorkout(
        WorkoutsTableCompanion.insert(
          id: id,
          startedAt: date,
          endedAt: Value(date.add(const Duration(hours: 1))),
          totalVolumeKg: const Value(100),
        ),
        [
          WorkoutExercisesTableCompanion.insert(
            id: '${id}_exercise',
            workoutId: id,
            exerciseId: exerciseId,
            orderIndex: 0,
          ),
        ],
        [
          WorkoutSetsTableCompanion.insert(
            id: '${id}_set',
            workoutExerciseId: '${id}_exercise',
            setIndex: 0,
            weightKg: 20,
            reps: reps,
            isCompleted: const Value(true),
            rpeTimes10: Value(rpeTimes10),
            restSeconds: Value(restSeconds),
          ),
        ],
      );

  /// One workout, one exercise, N sets described as (weight, reps, rpe×10).
  Future<void> insertSets({
    required String id,
    required DateTime date,
    required String exerciseId,
    required List<(double, int, int?)> sets,
  }) =>
      dao.insertWorkout(
        WorkoutsTableCompanion.insert(
          id: id,
          startedAt: date,
          endedAt: Value(date.add(const Duration(hours: 1))),
          totalVolumeKg: Value(
            sets.fold<double>(0, (sum, s) => sum + s.$1 * s.$2),
          ),
        ),
        [
          WorkoutExercisesTableCompanion.insert(
            id: '${id}_exercise',
            workoutId: id,
            exerciseId: exerciseId,
            orderIndex: 0,
          ),
        ],
        [
          for (final (int index, (double weight, int reps, int? rpe))
              in sets.indexed)
            WorkoutSetsTableCompanion.insert(
              id: '${id}_set_$index',
              workoutExerciseId: '${id}_exercise',
              setIndex: index,
              weightKg: weight,
              reps: reps,
              isCompleted: const Value(true),
              rpeTimes10: Value(rpe),
            ),
        ],
      );

  test('balance ratios include accessory push and pull patterns', () async {
    await insertWorkout(
        id: 'push_workout',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        reps: 5);
    await insertWorkout(
        id: 'pull_workout',
        date: DateTime.utc(2026, 1, 6),
        exerciseId: 'pull',
        reps: 5);
    await insertWorkout(
        id: 'accessory_push_workout',
        date: DateTime.utc(2026, 1, 7),
        exerciseId: 'accessory_push',
        reps: 5);
    await insertWorkout(
        id: 'accessory_pull_workout',
        date: DateTime.utc(2026, 1, 8),
        exerciseId: 'accessory_pull',
        reps: 10);

    final result = await dao.watchBalanceRatios().first;
    // One working set each: two pushing, two pulling, whatever the load.
    expect(result.pushSets, 2);
    expect(result.pullSets, 2);
    expect(result.pushPullRatio, 1);
    expect(result.upperLowerRatio, isNull);
  });

  group('balance counts sets, not kilograms', () {
    test('bodyweight and assisted pulling counts as pulling', () async {
      // As volume these three pulling sets weighed nothing, and someone
      // whose pulling is pull-ups read as all push ("insufficient data").
      await insertSets(
        id: 'press',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        sets: [(60, 5, null), (60, 5, null), (60, 5, null)],
      );
      await insertSets(
        id: 'pullups',
        date: DateTime.utc(2026, 1, 6),
        exerciseId: 'pull',
        sets: [(0, 8, null), (0, 6, null), (-20, 8, null)],
      );

      final balance = await dao.watchBalanceRatios().first;
      expect(balance.pushSets, 3);
      expect(balance.pullSets, 3);
      expect(balance.pushPullRatio, 1);
    });

    test('a heavier set is still one set', () async {
      await insertSets(
        id: 'press',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        sets: [(200, 5, null)],
      );
      await insertSets(
        id: 'rows',
        date: DateTime.utc(2026, 1, 6),
        exerciseId: 'pull',
        sets: [(20, 5, null), (20, 5, null)],
      );

      expect((await dao.watchBalanceRatios().first).pushPullRatio, 0.5);
    });

    test('upper is pushing and pulling together, against the legs', () async {
      await database.into(database.exercisesTable).insert(
            ExercisesTableCompanion.insert(
              id: 'squat',
              slug: 'squat',
              name: 'Back Squat',
              category: 'strength',
              difficulty: 'beginner',
              movementPattern: 'kneeDominant',
              seedVersion: 17,
            ),
          );
      await database.into(database.exercisesTable).insert(
            ExercisesTableCompanion.insert(
              id: 'crunch',
              slug: 'crunch',
              name: 'Crunches',
              category: 'strength',
              difficulty: 'beginner',
              movementPattern: 'other',
              seedVersion: 17,
            ),
          );
      await insertSets(
        id: 'press',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        sets: [(60, 5, null), (60, 5, null)],
      );
      await insertSets(
        id: 'rows',
        date: DateTime.utc(2026, 1, 6),
        exerciseId: 'pull',
        sets: [(60, 5, null), (60, 5, null)],
      );
      await insertSets(
        id: 'legs',
        date: DateTime.utc(2026, 1, 7),
        exerciseId: 'squat',
        sets: [(100, 5, null), (100, 5, null)],
      );
      // On neither side.
      await insertSets(
        id: 'abs',
        date: DateTime.utc(2026, 1, 8),
        exerciseId: 'crunch',
        sets: [(0, 20, null), (0, 20, null)],
      );

      final balance = await dao.watchBalanceRatios().first;
      expect(balance.upperSets, 4);
      expect(balance.lowerSets, 2);
      expect(balance.upperLowerRatio, 2);
    });

    test('a set with no reps is not counted', () async {
      await insertSets(
        id: 'press',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        sets: [(60, 5, null), (60, 0, null)],
      );
      expect((await dao.watchBalanceRatios().first).pushSets, 1);
    });

    test('nothing logged is zero on every side, and no ratio', () async {
      final balance = await dao.watchBalanceRatios().first;
      expect(balance.pushSets, 0);
      expect(balance.upperSets, 0);
      expect(balance.pushPullRatio, isNull);
      expect(balance.upperLowerRatio, isNull);
    });
  });

  test('weekly muscle volume attributes primary muscle and preserves weeks',
      () async {
    await insertWorkout(
        id: 'muscle_workout',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        reps: 5);
    final result = await dao.watchWeeklyMuscleGroupVolume().first;
    expect(result, hasLength(1));
    expect(result.single.muscleName, 'Chest');
    expect(result.single.totalVolumeKg, 100);
  });

  test('an assisted set (negative weight) adds no volume, not less', () async {
    // 2026-11-12: summed as weight × reps, assisted pull-ups logged as
    // "-20" lowered the volume of everything they were counted with.
    await insertSets(
      id: 'mixed',
      date: DateTime.utc(2026, 1, 6),
      exerciseId: 'pull',
      sets: [(60, 5, null), (-20, 8, null)],
    );

    final balance = await dao.watchBalanceRatios().first;
    final muscles = await dao.watchWeeklyMuscleGroupVolume().first;

    // The assisted set is a set of pulling, though it adds no volume.
    expect(balance.pullSets, 2);
    expect(muscles.single.totalVolumeKg, 300);
  });

  test('rep distribution returns all boundaries and zero buckets', () async {
    await insertWorkout(
        id: 'low', date: DateTime.utc(2026, 1, 5), exerciseId: 'push', reps: 5);
    await insertWorkout(
        id: 'middle',
        date: DateTime.utc(2026, 1, 6),
        exerciseId: 'push',
        reps: 6);
    await insertWorkout(
        id: 'high',
        date: DateTime.utc(2026, 1, 7),
        exerciseId: 'push',
        reps: 13);
    final result = await dao.watchRepRangeDistribution().first;
    expect(result.map((row) => row.setCount), [1, 1, 1]);
    expect(result.map((row) => row.range), RepRange.values);
  });

  test('weekday distribution returns Monday-first seven rows', () async {
    await insertWorkout(
        id: 'monday',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        reps: 5);
    await insertWorkout(
        id: 'sunday',
        date: DateTime.utc(2026, 1, 11),
        exerciseId: 'push',
        reps: 5);
    final result = await dao.watchWeekdayDistribution().first;
    expect(result, hasLength(7));
    expect(result[0].workoutCount, 1);
    expect(result[6].workoutCount, 1);
  });

  test('weekday distribution applies the UTC offset to the day boundary',
      () async {
    // Monday 2026-01-05 22:30 UTC is already Tuesday at UTC+3.
    await insertWorkout(
        id: 'late',
        date: DateTime.utc(2026, 1, 5, 22, 30),
        exerciseId: 'push',
        reps: 5);
    final utc = await dao.watchWeekdayDistribution().first;
    expect(utc[0].workoutCount, 1);
    expect(utc[1].workoutCount, 0);
    final local = await dao
        .watchWeekdayDistribution(utcOffset: const Duration(hours: 3))
        .first;
    expect(local[0].workoutCount, 0);
    expect(local[1].workoutCount, 1);
    expect(local[1].trainingDayCount, 1);
  });

  test('RPE analytics pairs effort with session volume', () async {
    await insertWorkout(
        id: 'rpe',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        reps: 5,
        rpeTimes10: 75,
        restSeconds: 120);
    final result = await dao.watchRpeAnalytics().first;
    expect(result.single.averageRpe, 7.5);
    expect(result.single.volumeKg, 100);
  });

  test('RPE analytics reports whole-session volume when a set has no RPE',
      () async {
    await insertSets(
      id: 'partial_rpe',
      date: DateTime.utc(2026, 1, 5),
      exerciseId: 'push',
      sets: [(20, 10, 70), (20, 10, 90), (20, 10, null)],
    );
    final result = await dao.watchRpeAnalytics().first;
    // Averaged over the two sets that carry an RPE...
    expect(result.single.averageRpe, 8);
    // ...and says so, so an average across sessions can weight by it.
    expect(result.single.ratedSetCount, 2);
    // ...but the volume is the session's, matching every other volume
    // figure in the app rather than dropping the un-rated set's 200 kg.
    expect(result.single.volumeKg, 600);
  });

  test('RPE analytics omits a session with no RPE anywhere', () async {
    await insertSets(
      id: 'no_rpe',
      date: DateTime.utc(2026, 1, 5),
      exerciseId: 'push',
      sets: [(20, 10, null)],
    );
    expect(await dao.watchRpeAnalytics().first, isEmpty);
  });

  test('session volume load counts sets above the 1RM rep window', () async {
    await insertSets(
      id: 'high_rep',
      date: DateTime.utc(2026, 1, 5),
      exerciseId: 'push',
      sets: [(20, 20, null)],
    );
    await insertSets(
      id: 'low_rep',
      date: DateTime.utc(2026, 1, 6),
      exerciseId: 'push',
      sets: [(20, 10, null)],
    );
    final result = await dao.watchSessionVolumeLoad('push').first;
    // A 20-rep session is still work done; only the 1RM estimate needs the
    // reps-1-12 window, and dropping the session hid it from the history.
    expect(result.map((row) => row.volumeKg), [400, 200]);
  });

  test('unloaded sets stay out of every 1RM-derived figure', () async {
    await insertSets(
      id: 'bodyweight',
      date: DateTime.utc(2026, 1, 5),
      exerciseId: 'push',
      sets: [(0, 10, null)],
    );
    await insertSets(
      id: 'loaded',
      date: DateTime.utc(2026, 1, 6),
      exerciseId: 'pull',
      sets: [(20, 10, null)],
    );
    // Epley over a zero load estimates 0 kg, which is not a strength figure.
    expect(await dao.watchOneRMSeries('push').first, isEmpty);
    expect(
      (await dao.watchLoggedExercises().first).map((row) => row.exerciseId),
      ['pull'],
    );
    expect(
      (await dao.watchStrengthChange().first).map((row) => row.exerciseId),
      ['pull'],
    );
    // The work itself is still counted where volume is the measure.
    expect(
      (await dao.watchSessionVolumeLoad('push').first).single.volumeKg,
      0,
    );
  });

  test('rest analytics reports average and recorded set count', () async {
    await insertWorkout(
        id: 'rest',
        date: DateTime.utc(2026, 1, 5),
        exerciseId: 'push',
        reps: 5,
        restSeconds: 90);
    final result = await dao.watchRestAnalytics().first;
    expect(result.single.averageRestSeconds, 90);
    expect(result.single.recordedSetCount, 1);
  });

  group('weekly muscle volume, first day of the week', () {
    test('the week a workout belongs to follows the first day', () async {
      // Sun 11 Jan 2026, noon UTC.
      await insertWorkout(
        id: 'sunday',
        date: DateTime.utc(2026, 1, 11, 12),
        exerciseId: 'push',
        reps: 5,
      );

      final Map<WeekStart, DateTime> expected = <WeekStart, DateTime>{
        WeekStart.monday: DateTime(2026, 1, 5),
        WeekStart.sunday: DateTime(2026, 1, 11),
        WeekStart.saturday: DateTime(2026, 1, 10),
      };
      for (final WeekStart start in WeekStart.values) {
        final result =
            await dao.watchWeeklyMuscleGroupVolume(weekStart: start).first;
        expect(result.single.weekStart, expected[start], reason: '$start');
        expect(result.single.totalVolumeKg, 100, reason: '$start');
      }
    });

    test('and the device time, not UTC', () async {
      // Sat 10 Jan 21:30 UTC is Sun 11 Jan 00:30 at UTC+3.
      await insertWorkout(
        id: 'late',
        date: DateTime.utc(2026, 1, 10, 21, 30),
        exerciseId: 'push',
        reps: 5,
      );

      final utc = await dao
          .watchWeeklyMuscleGroupVolume(weekStart: WeekStart.sunday)
          .first;
      final local = await dao
          .watchWeeklyMuscleGroupVolume(
            weekStart: WeekStart.sunday,
            utcOffset: const Duration(hours: 3),
          )
          .first;

      expect(utc.single.weekStart, DateTime(2026, 1, 4));
      expect(local.single.weekStart, DateTime(2026, 1, 11));
    });
  });

  group('watchFirstWorkoutAt', () {
    Future<void> workout(String id, DateTime startedAt, {bool ended = true}) =>
        dao.insertWorkout(
          WorkoutsTableCompanion.insert(
            id: id,
            startedAt: startedAt,
            endedAt: ended
                ? Value(startedAt.add(const Duration(hours: 1)))
                : const Value.absent(),
          ),
          const [],
          const [],
        );

    test('is null with no workouts', () async {
      expect(await dao.watchFirstWorkoutAt().first, isNull);
    });

    test('is the earliest finished workout, not one still open', () async {
      await workout('open', DateTime(2025, 1, 1), ended: false);
      await workout('later', DateTime(2026, 3, 1));
      await workout('first', DateTime(2025, 6, 1, 9, 30));

      expect(
          await dao.watchFirstWorkoutAt().first, DateTime(2025, 6, 1, 9, 30));
    });
  });

  group('a range with nothing in it', () {
    Future<void> finished(String id, DateTime startedAt) => dao.insertWorkout(
          WorkoutsTableCompanion.insert(
            id: id,
            startedAt: startedAt,
            endedAt: Value(startedAt.add(const Duration(hours: 1))),
            totalVolumeKg: const Value(1000),
          ),
          const [],
          const [],
        );

    /// Every week bucket from the one holding [since] to the current one.
    List<DateTime> weeksFrom(DateTime since) {
      DateTime bucket(DateTime t) => DateFormatters.weekBucketStart(t,
          weekStart: WeekStart.monday, utcOffset: Duration.zero);
      final List<DateTime> weeks = <DateTime>[];
      for (DateTime w = bucket(since);
          !w.isAfter(bucket(DateTime.now()));
          w = DateFormatters.nextWeek(w)) {
        weeks.add(w);
      }
      return weeks;
    }

    test('stays empty unless the caller says training began before it',
        () async {
      final DateTime since = DateTime.now().subtract(const Duration(days: 30));
      await finished('old', since.subtract(const Duration(days: 100)));

      expect(await dao.watchWeeklyVolume(since: since).first, isEmpty);
      expect(await dao.watchWorkoutFrequency(since: since).first, isEmpty);
    });

    test('is every week of the range at zero after a break', () async {
      final DateTime since = DateTime.now().subtract(const Duration(days: 30));
      await finished('old', since.subtract(const Duration(days: 100)));

      final volume =
          await dao.watchWeeklyVolume(since: since, fillEmptyRange: true).first;
      final frequency = await dao
          .watchWorkoutFrequency(since: since, fillEmptyRange: true)
          .first;

      expect(volume.map((w) => w.weekStart), weeksFrom(since));
      expect(volume.every((w) => w.totalVolumeKg == 0), isTrue);
      expect(frequency.map((w) => w.weekStart), weeksFrom(since));
      expect(frequency.every((w) => w.workoutCount == 0), isTrue);
    });

    test('all-time has no range to fill', () async {
      expect(
        await dao.watchWorkoutFrequency(fillEmptyRange: true).first,
        isEmpty,
      );
    });

    test('a range with workouts is filled as before', () async {
      final DateTime since = DateTime.now().subtract(const Duration(days: 30));
      await finished(
          'recent', DateTime.now().subtract(const Duration(days: 3)));

      final List<WorkoutFrequency> plain =
          await dao.watchWorkoutFrequency(since: since).first;
      final List<WorkoutFrequency> flagged = await dao
          .watchWorkoutFrequency(since: since, fillEmptyRange: true)
          .first;
      expect(flagged.map((w) => (w.weekStart, w.workoutCount)),
          plain.map((w) => (w.weekStart, w.workoutCount)));
    });

    test('watchLastWorkoutAt is the latest finished workout', () async {
      expect(await dao.watchLastWorkoutAt().first, isNull);
      await finished('a', DateTime(2026, 4, 1, 18));
      await finished('b', DateTime(2026, 9, 2, 7, 15));
      await dao.insertWorkout(
        WorkoutsTableCompanion.insert(
          id: 'open',
          startedAt: DateTime(2026, 10, 1),
        ),
        const [],
        const [],
      );
      expect(await dao.watchLastWorkoutAt().first, DateTime(2026, 9, 2, 7, 15));
    });
  });
}
