/// Brings an export written against an older database schema up to the
/// current one, so a backup or export file survives app updates.
///
/// ADR-7: "Older versions are migrated by explicit, tested migration
/// functions." Each step mirrors the `AppDatabase.onUpgrade` step with the
/// same number, applied to exported rows instead of live tables. Only what
/// an export can observe needs a step body: a new nullable or defaulted
/// column needs nothing (the import leaves it to the column default), but a
/// new table must appear (a replace refuses an export that omits a user
/// table) and a backfilled column must be backfilled the same way.
///
/// Changing the schema? Add the step here in the same change. The test
/// suite fails if any version between [kOldestUpgradableSchemaVersion] and
/// `AppDatabase.schemaVersion` has no step.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../features/settings/domain/export_envelope.dart';
import '../set_volume.dart';

/// The oldest schema any build of the app has exported. Every version this
/// repository has shipped is 5 or later; anything older predates it and is
/// refused rather than guessed at.
const int kOldestUpgradableSchemaVersion = 5;

typedef ExportTables = Map<String, List<Map<String, Object?>>>;

/// Steps keyed by the schema version they upgrade *from*. Each mutates the
/// copy of the tables it is handed.
@visibleForTesting
final Map<int, void Function(ExportTables tables)> exportSchemaUpgrades = {
  // v5 -> v6: indexes only.
  5: (tables) {},
  // v6 -> v7: profiles table (ADR-8).
  6: (tables) => tables.putIfAbsent('profiles_table', () => []),
  // v7 -> v8: explicit custom-exercise marker, backfilled from the old
  // `seed_version == 0` convention exactly as the database migration does.
  7: (tables) {
    for (final Map<String, Object?> row
        in tables['exercises_table'] ?? const []) {
      row.putIfAbsent('is_custom', () => row['seed_version'] == 0 ? 1 : 0);
    }
  },
  // v8 -> v9: profiles.weekly_session_target, nullable.
  8: (tables) {},
  // v9 -> v10: exercises.is_time_based (default false) and
  // workout_sets.duration_seconds (nullable).
  9: (tables) {},
  // v10 -> v11: superset_group_id on template and workout exercises,
  // nullable.
  10: (tables) {},
  // v11 -> v12: day templates no program links to are removed, as the
  // database migration removes them, so restoring an older backup does not
  // bring them back.
  11: (tables) {
    final Set<Object?> linked = {
      for (final Map<String, Object?> row
          in tables['program_templates_table'] ?? const [])
        row['template_id'],
    };
    final List<Map<String, Object?>>? templates = tables['templates_table'];
    if (templates == null) return;
    final Set<Object?> orphans = {
      for (final Map<String, Object?> row in templates)
        if (!linked.contains(row['id'])) row['id'],
    };
    if (orphans.isEmpty) return;
    templates.removeWhere((row) => orphans.contains(row['id']));
    tables['template_exercises_table']
        ?.removeWhere((row) => orphans.contains(row['template_id']));
  },
  // v12 -> v13: a workout holding an assisted set (negative weight) has its
  // stored total recomputed, as the database migration does, so restoring
  // an older backup does not bring the reduced total back.
  12: (tables) {
    final Map<Object?, Map<String, Object?>> exerciseById = {
      for (final Map<String, Object?> row
          in tables['workout_exercises_table'] ?? const [])
        row['id']: row,
    };
    final Map<Object?, double> volumeByWorkout = {};
    final Set<Object?> withAssisted = {};
    for (final Map<String, Object?> set
        in tables['workout_sets_table'] ?? const []) {
      final Map<String, Object?>? exercise =
          exerciseById[set['workout_exercise_id']];
      if (exercise == null) continue;
      final Object? workoutId = exercise['workout_id'];
      final double weight = (set['weight_kg'] as num?)?.toDouble() ?? 0;
      final int reps = (set['reps'] as num?)?.toInt() ?? 0;
      if (weight < 0) withAssisted.add(workoutId);
      final bool counted = set['is_completed'] == 1 &&
          (set['is_warmup'] ?? 0) == 0 &&
          (exercise['is_warmup'] ?? 0) == 0;
      if (counted) {
        volumeByWorkout[workoutId] =
            (volumeByWorkout[workoutId] ?? 0) + setVolumeKg(weight, reps);
      }
    }
    for (final Map<String, Object?> workout
        in tables['workouts_table'] ?? const []) {
      if (withAssisted.contains(workout['id'])) {
        workout['total_volume_kg'] = volumeByWorkout[workout['id']] ?? 0.0;
      }
    }
  },
};

/// Returns [envelope] upgraded to [toSchemaVersion], or [envelope] itself if
/// it is already there. Never mutates [envelope].
///
/// Throws [ImportValidationException] for an export from a newer schema
/// (this build cannot know what it contains) or one older than
/// [kOldestUpgradableSchemaVersion].
ImportEnvelope upgradeEnvelope(
  ImportEnvelope envelope, {
  required int toSchemaVersion,
}) {
  final int from = envelope.dbSchemaVersion;
  if (from == toSchemaVersion) return envelope;
  if (from > toSchemaVersion) {
    throw ImportValidationException(
      'This backup was made by a newer version of Liftanium (database schema '
      '$from; this app uses $toSchemaVersion). Update the app before '
      'importing it.',
      problem: ImportProblem.madeByNewerApp,
    );
  }
  if (from < kOldestUpgradableSchemaVersion) {
    throw ImportValidationException(
      'This backup is too old to import (database schema $from; the oldest '
      'supported is $kOldestUpgradableSchemaVersion).',
      problem: ImportProblem.tooOld,
    );
  }

  // Rows are copied so the caller's envelope — possibly shown in an import
  // preview — is never changed underneath it.
  final ExportTables tables = {
    for (final entry in envelope.tables.entries)
      entry.key: [
        for (final row in entry.value) Map<String, Object?>.of(row),
      ],
  };
  for (int version = from; version < toSchemaVersion; version++) {
    final step = exportSchemaUpgrades[version];
    if (step == null) {
      // Unreachable while the completeness test passes; fail closed rather
      // than import data a missing step would have transformed.
      throw ImportValidationException(
        'This app cannot upgrade a backup from database schema $version.',
        problem: ImportProblem.tooOld,
      );
    }
    // The steps run before the rows are validated (they turn an old
    // backup's rows into today's, and validation checks today's shape),
    // so they meet the file's values as they are. A value of the wrong
    // type ("12.5" where a number belongs) made a cast throw a TypeError,
    // reported as "import failed" instead of a damaged file (found by
    // `parser_fuzz_test.dart`, 2026-12-20). The steps only read and
    // rewrite plain maps, so a TypeError here can only come from the
    // file.
    try {
      step(tables);
    } on TypeError catch (error) {
      throw ImportValidationException(
        'Invalid backup: a value has the wrong type while upgrading from '
        'database schema $version ($error).',
      );
    }
  }

  return ImportEnvelope(
    formatVersion: envelope.formatVersion,
    dbSchemaVersion: toSchemaVersion,
    appVersion: envelope.appVersion,
    exportedAt: envelope.exportedAt,
    tables: tables,
  );
}
