import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/muscle_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';

/// `HAVING total_volume_kg > 0` read the column of that name in
/// `workouts_table`, from one workout SQLite picked, not the group's sum.
/// When that workout was bodyweight only, the whole group was dropped.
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
    await exercises.upsertExercises([
      ExercisesTableCompanion.insert(
        id: 'dip',
        slug: 'dip',
        name: 'Dip',
        category: 'strength',
        difficulty: 'beginner',
        movementPattern: 'horizontalPush',
        seedVersion: 1,
      ),
    ]);
    await exercises.replaceMuscleLinks('dip', [
      ExerciseMusclesTableCompanion.insert(
        id: 'dip_m',
        exerciseId: 'dip',
        muscleId: 'chest',
        role: 'primary',
      ),
    ]);
  });

  tearDown(() => database.close());

  Future<List<double>> volumesAfter(List<double> weights) async {
    for (final (int i, double kg) in weights.indexed) {
      final DateTime at = DateTime.utc(2026, 11, 1 + i, 9);
      await WorkoutDao(database).insertWorkout(
        WorkoutsTableCompanion.insert(
          id: 'w$i',
          startedAt: at,
          endedAt: Value(at.add(const Duration(hours: 1))),
          totalVolumeKg: Value(kg * 8),
        ),
        [
          WorkoutExercisesTableCompanion.insert(
            id: 'we$i',
            workoutId: 'w$i',
            exerciseId: 'dip',
            orderIndex: 0,
          ),
        ],
        [
          WorkoutSetsTableCompanion.insert(
            id: 's$i',
            workoutExerciseId: 'we$i',
            setIndex: 0,
            weightKg: kg,
            reps: 8,
            isCompleted: const Value(true),
          ),
        ],
      );
    }
    return (await WorkoutDao(database).watchMuscleGroupVolume().first)
        .map((group) => group.totalVolumeKg)
        .toList();
  }

  test('a bodyweight workout does not hide the weighted ones', () async {
    expect(await volumesAfter([0, 20, 20, 20]), [480]);
  });

  test('nor when it comes last', () async {
    expect(await volumesAfter([20, 20, 0]), [320]);
  });

  test('a group with only bodyweight sets has no volume to list', () async {
    expect(await volumesAfter([0, 0]), isEmpty);
  });
}
