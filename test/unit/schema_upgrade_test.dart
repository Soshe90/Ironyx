import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';

import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v11.dart' as v11;
import '../generated_migrations/schema_v12.dart' as v12;

/// Every schema the app has had, upgraded to the current one.
///
/// The snapshots in `drift_schemas/` were dumped from the commit before each
/// schema changed (2026-12-20). Versions 1 to 4, 6, 8 and 10 never existed
/// as a commit in this repository: the history starts at 5, and some steps
/// were made together. What reached users is 11 (1.0.0 to 1.0.5) and 13
/// (1.0.6 onwards); 12 lived for a few hours on 2026-11-12.
///
/// A database upgraded from any of them must be the same as a fresh install
/// (tables, columns, indexes, foreign keys), keep its rows, and pass
/// SQLite's own integrity and foreign-key checks.
///
/// When the schema changes: bump `schemaVersion`, then
///   dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
///   dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/generated_migrations/
/// and add the new version to [_historical] below.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  /// The current schema, as a fresh install creates it.
  late Map<String, Object> fresh;
  setUpAll(() async {
    final AppDatabase db = AppDatabase.forTesting();
    fresh = await _structure(db);
    await db.close();
  });

  for (final int from in _historical) {
    test('schema $from upgrades to exactly what a fresh install has', () async {
      final InitializedSchema schema = await _asInstalled(verifier, from);
      final AppDatabase db = AppDatabase.withExecutor(schema.newConnection());
      addTearDown(db.close);

      final Map<String, Object> upgraded = await _structure(db);
      expect(upgraded['tables'], fresh['tables']);
      // Every difference at once, not only the first.
      final List<String> differences = <String>[];
      for (final String key in <String>['columns', 'indexes', 'foreignKeys']) {
        final Map<String, Object> a = upgraded[key]! as Map<String, Object>;
        final Map<String, Object> b = fresh[key]! as Map<String, Object>;
        for (final String table in b.keys) {
          final Set<Object?> got = ((a[table] ?? <Object?>[]) as List).toSet();
          final Set<Object?> want = (b[table]! as List).toSet();
          for (final Object? item in want.difference(got)) {
            differences.add('$table: missing $key $item');
          }
          for (final Object? item in got.difference(want)) {
            differences.add('$table: extra $key $item');
          }
        }
      }
      expect(differences, isEmpty);
      await _expectHealthy(db);
    });
  }

  test('a 1.0.0-1.0.5 database (schema 11) keeps its data', () async {
    final InitializedSchema schema = await _asInstalled(verifier, 11);
    final v11.DatabaseAtV11 old = v11.DatabaseAtV11(schema.newConnection());
    await _fillV11(old);
    await old.close();

    final AppDatabase db = AppDatabase.withExecutor(schema.newConnection());
    addTearDown(db.close);
    await _expectKept(db);
    await _expectHealthy(db);
  });

  test('a schema 12 database keeps its data', () async {
    final InitializedSchema schema = await _asInstalled(verifier, 12);
    final v12.DatabaseAtV12 old = v12.DatabaseAtV12(schema.newConnection());
    await _fillV12(old);
    await old.close();

    final AppDatabase db = AppDatabase.withExecutor(schema.newConnection());
    addTearDown(db.close);
    await _expectKept(db);
    await _expectHealthy(db);
  });

  test('opening an upgraded database again changes nothing', () async {
    final InitializedSchema schema = await _asInstalled(verifier, 11);
    final v11.DatabaseAtV11 old = v11.DatabaseAtV11(schema.newConnection());
    await _fillV11(old);
    await old.close();

    final AppDatabase first = AppDatabase.withExecutor(schema.newConnection());
    final Map<String, Object> once = await _rows(first);
    await first.close();
    final AppDatabase second = AppDatabase.withExecutor(schema.newConnection());
    addTearDown(second.close);
    expect(await _rows(second), once);
  });
}

/// Schemas there is a snapshot of, older than the current one.
const List<int> _historical = <int>[5, 7, 9, 11, 12];

/// The indexes a real install at schema 7 or later already has. drift's
/// snapshots record only what drift declares, and these are created with
/// raw SQL (`AppDatabase._createIndexes`, in `onCreate` and at the
/// `from < 6` step), so a snapshot database lacks them although no real
/// one does. Copied as text, not read from the app: an index added to the
/// app later must come with an upgrade step, and this list is what tells
/// the test it did not (the list is unchanged since 1.0.0, checked
/// 2026-12-20).
const List<String> _indexesSinceSchema7 = <String>[
  'CREATE INDEX IF NOT EXISTS idx_exercise_aliases_exercise_id '
      'ON exercise_aliases_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_equipment_exercise_id '
      'ON exercise_equipment_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_equipment_equipment_id '
      'ON exercise_equipment_table (equipment_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_instructions_exercise_id '
      'ON exercise_instructions_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_media_exercise_id '
      'ON exercise_media_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_muscles_exercise_id '
      'ON exercise_muscles_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_muscles_muscle_id '
      'ON exercise_muscles_table (muscle_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_sources_exercise_id '
      'ON exercise_sources_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_tags_exercise_id '
      'ON exercise_tags_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_variations_parent_id '
      'ON exercise_variations_table (parent_exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_exercise_variations_exercise_id '
      'ON exercise_variations_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_muscles_parent_id '
      'ON muscles_table (parent_id)',
  'CREATE INDEX IF NOT EXISTS idx_program_templates_program_id '
      'ON program_templates_table (program_id)',
  'CREATE INDEX IF NOT EXISTS idx_program_templates_template_id '
      'ON program_templates_table (template_id)',
  'CREATE INDEX IF NOT EXISTS idx_template_exercises_template_id '
      'ON template_exercises_table (template_id)',
  'CREATE INDEX IF NOT EXISTS idx_template_exercises_exercise_id '
      'ON template_exercises_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_timer_intervals_session_id '
      'ON timer_intervals_table (session_id)',
  'CREATE INDEX IF NOT EXISTS idx_workout_exercises_workout_id '
      'ON workout_exercises_table (workout_id)',
  'CREATE INDEX IF NOT EXISTS idx_workout_exercises_exercise_id '
      'ON workout_exercises_table (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_workout_sets_workout_exercise_id '
      'ON workout_sets_table (workout_exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_workout_sets_exercise_set_index '
      'ON workout_sets_table (workout_exercise_id, set_index)',
  'CREATE INDEX IF NOT EXISTS idx_workouts_started_at '
      'ON workouts_table (started_at)',
  'CREATE INDEX IF NOT EXISTS idx_body_metrics_date '
      'ON body_metrics_table (date)',
];

/// A database at schema [version] as a real install of that time had it:
/// the snapshot, plus the raw-SQL indexes from schema 7 on.
Future<InitializedSchema> _asInstalled(
  SchemaVerifier verifier,
  int version,
) async {
  final InitializedSchema schema = await verifier.schemaAt(version);
  if (version >= 7) {
    final Set<String> tables = schema.rawDatabase
        .select("SELECT name FROM sqlite_master WHERE type = 'table'")
        .map((row) => row['name'] as String)
        .toSet();
    for (final String sql in _indexesSinceSchema7) {
      final String table = sql.split(' ON ').last.split(' (').first;
      if (tables.contains(table)) schema.rawDatabase.execute(sql);
    }
  }
  return schema;
}

/// 2026-11-01 09:00 UTC, in the seconds drift stores.
const int _t0 = 1793523600;

/// The data an ordinary user has: an exercise they trained, a workout with
/// a normal set, a warm-up and an assisted (negative-weight) set, a
/// program with one day, a body measurement and a profile.
Future<void> _fillV11(v11.DatabaseAtV11 db) async {
  await db.into(db.exercisesTable).insert(
        v11.ExercisesTableCompanion.insert(
          id: 'bench',
          slug: 'bench',
          name: 'Bench Press',
          category: 'strength',
          difficulty: 'beginner',
          movementPattern: 'push',
          seedVersion: 1,
        ),
      );
  await db.into(db.workoutsTable).insert(
        v11.WorkoutsTableCompanion.insert(
          id: 'w1',
          startedAt: _t0,
          endedAt: const Value(_t0 + 3600),
          // What an import stored before 2026-11-12: the assisted set
          // subtracted. Schema 13 recomputes it.
          totalVolumeKg: const Value(340),
        ),
      );
  await db.into(db.workoutExercisesTable).insert(
        v11.WorkoutExercisesTableCompanion.insert(
          id: 'we1',
          workoutId: 'w1',
          exerciseId: 'bench',
          orderIndex: 0,
        ),
      );
  for (final (String id, int index, double kg, int reps, int done, int warm)
      in <(String, int, double, int, int, int)>[
    ('s1', 0, 100, 5, 1, 0),
    ('s2', 1, -20, 8, 1, 0),
    ('s3', 2, 40, 10, 1, 1),
    ('s4', 3, 100, 5, 0, 0),
  ]) {
    await db.into(db.workoutSetsTable).insert(
          v11.WorkoutSetsTableCompanion.insert(
            id: id,
            workoutExerciseId: 'we1',
            setIndex: index,
            weightKg: kg,
            reps: reps,
            isCompleted: Value(done),
            isWarmup: Value(warm),
          ),
        );
  }
  await db.into(db.templatesTable).insert(
        v11.TemplatesTableCompanion.insert(
          id: 't1',
          name: 'Day A',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      );
  await db.into(db.templateExercisesTable).insert(
        v11.TemplateExercisesTableCompanion.insert(
          id: 'te1',
          templateId: 't1',
          exerciseId: 'bench',
          orderIndex: 0,
          targetSets: 3,
        ),
      );
  await db.into(db.programsTable).insert(
        v11.ProgramsTableCompanion.insert(
          id: 'p1',
          name: 'My plan',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      );
  await db.into(db.programTemplatesTable).insert(
        v11.ProgramTemplatesTableCompanion.insert(
          id: 'pt1',
          programId: 'p1',
          templateId: 't1',
          dayName: 'Monday',
          orderIndex: 0,
        ),
      );
  await db.into(db.bodyMetricsTable).insert(
        v11.BodyMetricsTableCompanion.insert(
          id: 'b1',
          date: _t0,
          weightKg: 96.5,
        ),
      );
  await db.into(db.profilesTable).insert(
        v11.ProfilesTableCompanion.insert(
          id: 'me',
          createdAt: _t0,
          updatedAt: _t0,
          displayName: const Value('Lifter'),
        ),
      );
}

/// The same data in schema 12's shape.
Future<void> _fillV12(v12.DatabaseAtV12 db) async {
  await db.into(db.exercisesTable).insert(
        v12.ExercisesTableCompanion.insert(
          id: 'bench',
          slug: 'bench',
          name: 'Bench Press',
          category: 'strength',
          difficulty: 'beginner',
          movementPattern: 'push',
          seedVersion: 1,
        ),
      );
  await db.into(db.workoutsTable).insert(
        v12.WorkoutsTableCompanion.insert(
          id: 'w1',
          startedAt: _t0,
          endedAt: const Value(_t0 + 3600),
          totalVolumeKg: const Value(340),
        ),
      );
  await db.into(db.workoutExercisesTable).insert(
        v12.WorkoutExercisesTableCompanion.insert(
          id: 'we1',
          workoutId: 'w1',
          exerciseId: 'bench',
          orderIndex: 0,
        ),
      );
  for (final (String id, int index, double kg, int reps, int done, int warm)
      in <(String, int, double, int, int, int)>[
    ('s1', 0, 100, 5, 1, 0),
    ('s2', 1, -20, 8, 1, 0),
    ('s3', 2, 40, 10, 1, 1),
    ('s4', 3, 100, 5, 0, 0),
  ]) {
    await db.into(db.workoutSetsTable).insert(
          v12.WorkoutSetsTableCompanion.insert(
            id: id,
            workoutExerciseId: 'we1',
            setIndex: index,
            weightKg: kg,
            reps: reps,
            isCompleted: Value(done),
            isWarmup: Value(warm),
          ),
        );
  }
  await db.into(db.templatesTable).insert(
        v12.TemplatesTableCompanion.insert(
          id: 't1',
          name: 'Day A',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      );
  await db.into(db.templateExercisesTable).insert(
        v12.TemplateExercisesTableCompanion.insert(
          id: 'te1',
          templateId: 't1',
          exerciseId: 'bench',
          orderIndex: 0,
          targetSets: 3,
        ),
      );
  await db.into(db.programsTable).insert(
        v12.ProgramsTableCompanion.insert(
          id: 'p1',
          name: 'My plan',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      );
  await db.into(db.programTemplatesTable).insert(
        v12.ProgramTemplatesTableCompanion.insert(
          id: 'pt1',
          programId: 'p1',
          templateId: 't1',
          dayName: 'Monday',
          orderIndex: 0,
        ),
      );
  await db.into(db.bodyMetricsTable).insert(
        v12.BodyMetricsTableCompanion.insert(
          id: 'b1',
          date: _t0,
          weightKg: 96.5,
        ),
      );
  await db.into(db.profilesTable).insert(
        v12.ProfilesTableCompanion.insert(
          id: 'me',
          createdAt: _t0,
          updatedAt: _t0,
          displayName: const Value('Lifter'),
        ),
      );
}

/// What [_fillV11] wrote, read through the current app's tables.
Future<void> _expectKept(AppDatabase db) async {
  final WorkoutsTableData workout =
      await db.select(db.workoutsTable).getSingle();
  expect(workout.id, 'w1');
  expect(workout.startedAt.toUtc(),
      DateTime.fromMillisecondsSinceEpoch(_t0 * 1000, isUtc: true));
  // Completed, not warm-up, and the assisted set adds nothing:
  // 100 x 5 = 500 (it was stored as 340).
  expect(workout.totalVolumeKg, 500);

  final List<WorkoutSetsTableData> sets = await (db.select(db.workoutSetsTable)
        ..orderBy([(t) => OrderingTerm.asc(t.setIndex)]))
      .get();
  expect(
      sets.map((s) => (s.weightKg, s.reps, s.isCompleted, s.isWarmup)),
      <(double, int, bool, bool)>[
        (100, 5, true, false),
        (-20, 8, true, false),
        (40, 10, true, true),
        (100, 5, false, false),
      ]);
  expect((await db.select(db.workoutExercisesTable).getSingle()).exerciseId,
      'bench');
  expect((await db.select(db.exercisesTable).getSingle()).name, 'Bench Press');
  expect((await db.select(db.programsTable).getSingle()).name, 'My plan');
  expect((await db.select(db.programTemplatesTable).getSingle()).dayName,
      'Monday');
  expect(
      (await db.select(db.templateExercisesTable).getSingle()).targetSets, 3);
  expect((await db.select(db.bodyMetricsTable).getSingle()).weightKg, 96.5);
  expect((await db.select(db.profilesTable).getSingle()).displayName, 'Lifter');
}

Future<void> _expectHealthy(AppDatabase db) async {
  expect(
    (await db.customSelect('PRAGMA integrity_check').getSingle())
        .data
        .values
        .single,
    'ok',
  );
  expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
}

/// Every user table's rows, for comparing two opens of one file.
Future<Map<String, Object>> _rows(AppDatabase db) async {
  final Map<String, Object> out = <String, Object>{};
  for (final String table in await _tables(db)) {
    out[table] =
        (await db.customSelect('SELECT * FROM "$table" ORDER BY 1').get())
            .map((QueryRow r) => r.data)
            .toList();
  }
  return out;
}

Future<List<String>> _tables(AppDatabase db) async => (await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%' ORDER BY name",
        )
        .get())
    .map((QueryRow r) => r.read<String>('name'))
    .toList();

/// Tables, and per table its columns, indexes and foreign keys, in a form
/// that compares by value.
Future<Map<String, Object>> _structure(AppDatabase db) async {
  final List<String> tables = await _tables(db);
  final Map<String, Object> columns = <String, Object>{};
  final Map<String, Object> indexes = <String, Object>{};
  final Map<String, Object> foreignKeys = <String, Object>{};
  for (final String table in tables) {
    columns[table] =
        (await db.customSelect('PRAGMA table_info("$table")').get())
            .map((QueryRow r) => <Object?>[
                  r.data['name'],
                  (r.data['type'] as String).toUpperCase(),
                  r.data['notnull'],
                  r.data['dflt_value'],
                  r.data['pk'],
                ].join('|'))
            .toList()
          ..sort();
    final List<String> idx = <String>[];
    for (final QueryRow r
        in await db.customSelect('PRAGMA index_list("$table")').get()) {
      final String name = r.read<String>('name');
      final String cols =
          (await db.customSelect('PRAGMA index_info("$name")').get())
              .map((QueryRow c) => c.data['name'])
              .join(',');
      // Automatic indexes are named by SQLite itself; compare their shape.
      final String shown = name.startsWith('sqlite_autoindex') ? 'auto' : name;
      idx.add('$shown|${r.data['unique']}|$cols');
    }
    indexes[table] = idx..sort();
    foreignKeys[table] =
        (await db.customSelect('PRAGMA foreign_key_list("$table")').get())
            .map((QueryRow r) => <Object?>[
                  r.data['table'],
                  r.data['from'],
                  r.data['to'],
                  r.data['on_update'],
                  r.data['on_delete'],
                ].join('|'))
            .toList()
          ..sort();
  }
  return <String, Object>{
    'tables': tables,
    'columns': columns,
    'indexes': indexes,
    'foreignKeys': foreignKeys,
  };
}
