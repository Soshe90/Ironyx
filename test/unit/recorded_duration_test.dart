import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/providers.dart';
import 'package:ironyx/features/tracker/domain/active_workout_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How long a finished workout is recorded as having lasted.
void main() {
  final DateTime start = DateTime.utc(2026, 12, 16, 17);

  test('an ordinary workout keeps its length, up to the limit', () {
    expect(
      recordedDurationSeconds(start, start.add(const Duration(minutes: 55))),
      3300,
    );
    expect(recordedDurationSeconds(start, start), 0);
    expect(
      recordedDurationSeconds(start, start.add(maxRecordedWorkoutDuration)),
      maxRecordedWorkoutDuration.inSeconds,
    );
  });

  test('a workout left open has no length, nor one that ends before it began',
      () {
    expect(
      recordedDurationSeconds(
        start,
        start.add(maxRecordedWorkoutDuration + const Duration(seconds: 1)),
      ),
      isNull,
    );
    expect(
      recordedDurationSeconds(start, start.subtract(const Duration(hours: 1))),
      isNull,
    );
  });

  test('finishing one from yesterday saves it without a duration', () async {
    final AppDatabase database = AppDatabase.forTesting();
    addTearDown(database.close);
    await ExerciseDao(database).upsertExercises([
      ExercisesTableCompanion.insert(
        id: 'bench',
        slug: 'bench',
        name: 'Bench Press',
        category: 'strength',
        difficulty: 'beginner',
        movementPattern: 'horizontalPush',
        seedVersion: 1,
        isBodyweight: const Value(false),
      ),
    ]);
    final DateTime yesterday =
        DateTime.now().toUtc().subtract(const Duration(hours: 24));
    SharedPreferences.setMockInitialValues(<String, Object>{
      'active_workout_draft': jsonEncode(<String, Object>{
        'id': 'w',
        'startedAt': yesterday.toIso8601String(),
        'exercises': <Object>[
          <String, Object>{
            'id': 'we',
            'exerciseId': 'bench',
            'name': 'Bench Press',
            'sets': <Object>[
              <String, Object>{
                'id': 's',
                'weightKg': 60,
                'reps': 5,
                'isCompleted': true,
              },
            ],
          },
        ],
      }),
    });
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        sharedPreferencesProvider
            .overrideWithValue(await SharedPreferences.getInstance()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(activeWorkoutProvider.notifier).save();

    final WorkoutsTableData saved =
        await database.select(database.workoutsTable).getSingle();
    expect(saved.durationSeconds, isNull);
    expect(saved.endedAt, isNotNull);
    expect(saved.totalVolumeKg, 300);
  });
}
