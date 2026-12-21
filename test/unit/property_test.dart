import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/core/formatters/date_formatters.dart';
import 'package:ironyx/core/formatters/unit_formatters.dart';
import 'package:ironyx/core/formatters/week_start.dart';
import 'package:ironyx/core/services/data_export_service.dart';
import 'package:ironyx/core/set_volume.dart';
import 'package:ironyx/features/progress/domain/progress_calculators.dart';
import 'package:ironyx/features/settings/domain/export_envelope.dart';
import 'package:ironyx/l10n/app_localizations.dart';

/// Rules that must hold for any input, checked over many generated ones
/// from fixed seeds (a failure names its case and replays exactly).
///
/// The most useful are the pairs: rules written once in Dart and once in
/// SQL (set volume, the weekly bucket). Screens use one and charts the
/// other, so if they ever disagree the app contradicts itself.
///
/// The week tests are also run in three time zones by CI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppLocalizations en;
  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('weights', () {
    test('a weight typed in either unit shows back exactly as typed', () {
      final Random random = Random(1);
      for (final WeightUnit unit in WeightUnit.values) {
        for (int i = 0; i < _cases; i++) {
          // Up to two decimals, as the set fields accept.
          final double typed = random.nextInt(100000) / 100;
          final double stored = UnitFormatters.toKg(typed, unit);
          final String shown =
              UnitFormatters.weight(stored, unit, en, withUnit: false);
          expect(double.parse(shown.replaceAll(',', '')), typed,
              reason: '$typed ${unit.name} -> $stored kg -> "$shown"');
        }
      }
    });

    test('converting to kilograms and back is the identity', () {
      final Random random = Random(2);
      for (final WeightUnit unit in WeightUnit.values) {
        for (int i = 0; i < _cases; i++) {
          final double kg = (random.nextDouble() - 0.1) * 1000;
          final double back =
              UnitFormatters.toKg(UnitFormatters.fromKg(kg, unit), unit);
          expect(back, closeTo(kg, 1e-9), reason: '$kg kg in ${unit.name}');
        }
      }
    });
  });

  group('set volume', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase.forTesting());
    tearDown(() => db.close());

    test('the Dart rule and the SQL rule agree for any set', () async {
      final Random random = Random(3);
      for (int i = 0; i < _cases; i++) {
        final double weight = switch (random.nextInt(4)) {
          0 => 0,
          1 => -random.nextInt(60).toDouble(),
          _ => random.nextInt(40000) / 100,
        };
        final int reps =
            random.nextInt(5) == 0 ? -random.nextInt(3) : random.nextInt(50);
        final double dart = setVolumeKg(weight, reps);
        final double sql = (await db.customSelect(
          'SELECT ${kSqlSetVolume.replaceAll('ws.', '')} AS v '
          'FROM (SELECT ? AS weight_kg, ? AS reps)',
          variables: <Variable<Object>>[
            Variable<double>(weight),
            Variable<int>(reps),
          ],
        ).getSingle())
            .read<double>('v');
        expect(sql, dart, reason: '$weight kg x $reps');
        expect(dart, greaterThanOrEqualTo(0));
      }
    });
  });

  group('estimated one-rep max', () {
    test('is never below the weight lifted, and grows with weight and reps',
        () {
      final Random random = Random(4);
      for (int i = 0; i < _cases; i++) {
        final double weight = random.nextInt(30000) / 100 + 0.5;
        final int reps = 1 + random.nextInt(30);
        final double estimate = epleyOneRepMax(weight, reps);
        expect(estimate, greaterThanOrEqualTo(weight));
        expect(
            epleyOneRepMax(weight, reps + 1), greaterThanOrEqualTo(estimate));
        expect(epleyOneRepMax(weight + 2.5, reps), greaterThan(estimate));
        expect(epleyOneRepMax(-weight, reps), 0);
        expect(epleyOneRepMax(weight, 0), 0);
      }
    });
  });

  group('weeks and days', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase.forTesting());
    tearDown(() => db.close());

    test(
        'the Dart week bucket and the SQL one agree for any workout, week '
        'start and time zone', () async {
      final Random random = Random(5);
      for (int i = 0; i < _cases; i++) {
        // 2020 to 2031, to the second.
        final int epoch = 1577836800 + random.nextInt(378691200);
        final DateTime instant =
            DateTime.fromMillisecondsSinceEpoch(epoch * 1000, isUtc: true);
        // UTC-12:00 to UTC+14:00 in quarter hours, as real zones are.
        final Duration offset =
            Duration(minutes: -720 + 15 * random.nextInt(105));
        final WeekStart weekStart =
            WeekStart.values[random.nextInt(WeekStart.values.length)];
        final DateTime dart = DateFormatters.weekBucketStart(
          instant,
          weekStart: weekStart,
          utcOffset: offset,
        );
        final String sql = (await db.customSelect(
          'SELECT ${WorkoutDao.weekBucketSql('?', weekStart, offset)} '
          'AS d',
          variables: <Variable<Object>>[Variable<int>(epoch)],
        ).getSingle())
            .read<String>('d');
        final String dartDay = '${dart.year.toString().padLeft(4, '0')}-'
            '${dart.month.toString().padLeft(2, '0')}-'
            '${dart.day.toString().padLeft(2, '0')}';
        expect(sql, dartDay,
            reason: '$instant, offset $offset, ${weekStart.name}');
      }
    });

    test(
        'a week starts on its first day, at midnight, at most six days '
        'before, and the next one seven days on', () {
      final Random random = Random(6);
      for (int i = 0; i < _cases; i++) {
        final DateTime date = DateTime(
          2020 + random.nextInt(12),
          1 + random.nextInt(12),
          1 + random.nextInt(28),
          random.nextInt(24),
          random.nextInt(60),
        );
        for (final WeekStart weekStart in WeekStart.values) {
          final DateTime start = DateFormatters.startOfWeek(date, weekStart);
          final String why = '$date, ${weekStart.name}';
          expect(start.weekday, weekStart.weekday, reason: why);
          expect((start.hour, start.minute), (0, 0), reason: why);
          final int back = DateFormatters.calendarDaysBetween(start, date);
          expect(back, inInclusiveRange(0, 6), reason: why);
          expect(
            DateFormatters.calendarDaysBetween(
              start,
              DateFormatters.nextWeek(start),
            ),
            7,
            reason: why,
          );
          expect(DateFormatters.previousWeek(DateFormatters.nextWeek(start)),
              start,
              reason: why);
        }
      }
    });

    test('counting days is antisymmetric and adds up', () {
      final Random random = Random(7);
      DateTime any() => DateTime(
            2020 + random.nextInt(12),
            1 + random.nextInt(12),
            1 + random.nextInt(28),
            random.nextInt(24),
          );
      for (int i = 0; i < _cases; i++) {
        final DateTime a = any(), b = any(), c = any();
        expect(DateFormatters.calendarDaysBetween(a, b),
            -DateFormatters.calendarDaysBetween(b, a));
        expect(
          DateFormatters.calendarDaysBetween(a, b) +
              DateFormatters.calendarDaysBetween(b, c),
          DateFormatters.calendarDaysBetween(a, c),
          reason: '$a, $b, $c',
        );
      }
    });
  });

  group('export and import', () {
    late Directory snapshots;
    setUp(() => snapshots = Directory.systemTemp.createTempSync('prop_snap'));
    tearDown(() => snapshots.deleteSync(recursive: true));

    test('any user data survives export, import and export unchanged',
        () async {
      const DataExportService service = DataExportService();
      for (int seed = 0; seed < _roundTrips; seed++) {
        final AppDatabase source = AppDatabase.forTesting();
        await _randomUserData(source, Random(seed));
        final String first = await service.buildJsonExport(source);
        await source.close();

        final AppDatabase destination = AppDatabase.forTesting();
        await service.applyImport(
          destination,
          service.parseImport(first),
          mode: ImportMode.replace,
          snapshotDirPath: snapshots.path,
        );
        final String second = await service.buildJsonExport(destination);
        await destination.close();

        expect(
          (jsonDecode(second) as Map<String, dynamic>)['tables'],
          (jsonDecode(first) as Map<String, dynamic>)['tables'],
          reason: 'seed $seed',
        );
      }
    });
  });
}

const int _cases = 500;
const int _roundTrips = 25;

const List<String> _names = <String>[
  'Bench Press',
  'Squat',
  'ضغط بار على مقعد مستوٍ',
  'Curl "21s", strict',
  'Row\nwith a new line',
  '😀 Pull-up',
];

/// Workouts with sets (normal, warm-up, assisted, unfinished), notes in
/// any script, body measurements: the shapes real data takes.
Future<void> _randomUserData(AppDatabase db, Random random) async {
  final ExerciseDao exercises = ExerciseDao(db);
  await exercises.upsertExercises(<ExercisesTableCompanion>[
    for (int e = 0; e < _names.length; e++)
      ExercisesTableCompanion.insert(
        id: 'ex$e',
        slug: 'ex$e',
        name: _names[e],
        category: 'strength',
        difficulty: 'beginner',
        movementPattern: 'other',
        seedVersion: e.isEven ? 1 : 0,
        isCustom: Value(e.isOdd),
      ),
  ]);
  final WorkoutDao workouts = WorkoutDao(db);
  final int count = 1 + random.nextInt(6);
  for (int w = 0; w < count; w++) {
    final DateTime start = DateTime.utc(2026, 1 + random.nextInt(12),
        1 + random.nextInt(28), random.nextInt(24), random.nextInt(60));
    final int exerciseCount = 1 + random.nextInt(3);
    final List<WorkoutExercisesTableCompanion> wes =
        <WorkoutExercisesTableCompanion>[];
    final List<WorkoutSetsTableCompanion> sets = <WorkoutSetsTableCompanion>[];
    for (int e = 0; e < exerciseCount; e++) {
      wes.add(
        WorkoutExercisesTableCompanion.insert(
          id: 'w${w}e$e',
          workoutId: 'w$w',
          exerciseId: 'ex${random.nextInt(_names.length)}',
          orderIndex: e,
          note: Value(
              random.nextBool() ? _names[random.nextInt(_names.length)] : null),
          isWarmup: Value(random.nextInt(8) == 0),
        ),
      );
      final int setCount = 1 + random.nextInt(5);
      for (int s = 0; s < setCount; s++) {
        sets.add(
          WorkoutSetsTableCompanion.insert(
            id: 'w${w}e${e}s$s',
            workoutExerciseId: 'w${w}e$e',
            setIndex: s,
            weightKg: random.nextInt(6) == 0
                ? -random.nextInt(40).toDouble()
                : random.nextInt(30000) / 100,
            reps: random.nextInt(25),
            isCompleted: Value(random.nextInt(5) > 0),
            isWarmup: Value(random.nextInt(6) == 0),
          ),
        );
      }
    }
    await workouts.insertWorkout(
      WorkoutsTableCompanion.insert(
        id: 'w$w',
        startedAt: start,
        endedAt: Value(random.nextBool()
            ? start.add(Duration(minutes: 20 + random.nextInt(100)))
            : null),
        note: Value(
            random.nextBool() ? _names[random.nextInt(_names.length)] : null),
        totalVolumeKg: Value(random.nextInt(100000) / 10),
      ),
      wes,
      sets,
    );
  }
  for (int b = 0; b < random.nextInt(4); b++) {
    await db.into(db.bodyMetricsTable).insert(
          BodyMetricsTableCompanion.insert(
            id: 'b$b',
            date: DateTime.utc(2026, 1 + b, 1),
            weightKg: 60 + random.nextInt(600) / 10,
          ),
        );
  }
}
