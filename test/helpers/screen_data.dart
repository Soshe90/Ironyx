import 'package:drift/drift.dart' show Value;
import 'package:ironyx/core/database/app_database.dart';
import 'package:ironyx/core/database/daos/body_metrics_dao.dart';
import 'package:ironyx/core/database/daos/exercise_dao.dart';
import 'package:ironyx/core/database/daos/program_dao.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';

/// Data every main screen has something to show from: exercises, eight
/// workouts over the last weeks (the latest today), a program and body
/// measurements. Shared by the screen pictures (`test/golden`) and the
/// accessibility checks (`test/widget/accessibility_test.dart`).
Future<void> seedScreens(AppDatabase db) async {
  final ExerciseDao exercises = ExerciseDao(db);
  final WorkoutDao workouts = WorkoutDao(db);
  final ProgramDao programs = ProgramDao(db);
  final BodyMetricsDao metrics = BodyMetricsDao(db);

  await exercises.upsertExercises(<ExercisesTableCompanion>[
    for (final (String id, String name, String pattern)
        in <(String, String, String)>[
      ('bench', 'Barbell Bench Press', 'horizontalPush'),
      ('squat', 'Back Squat', 'kneeDominant'),
      ('row', 'Seated Cable Row', 'horizontalPull'),
      ('ohp', 'Overhead Press', 'verticalPush'),
      ('pullup', 'Pull-Up', 'verticalPull'),
      ('dead', 'Deadlift', 'hipDominant'),
    ])
      ExercisesTableCompanion.insert(
        id: id,
        slug: id,
        name: name,
        category: 'strength',
        difficulty: 'intermediate',
        movementPattern: pattern,
        seedVersion: 1,
      ),
  ]);

  // Several weeks of workouts so the charts and streak have something to
  // draw, with the most recent one today.
  final DateTime now = DateTime.now();
  for (var i = 0; i < 8; i++) {
    final DateTime started = now.subtract(Duration(days: i * 3));
    final String wid = 'w${i + 1}';
    // Derived from the sets below, exactly as `save` does. A made-up
    // total here would put a figure on the detail screen that its own
    // per-exercise rows contradict.
    var totalVolumeKg = 0.0;
    for (var s = 0; s < 3; s++) {
      totalVolumeKg += (80 + s * 5 - i) * (8 - s);
      totalVolumeKg += (100 + s * 10 - i) * 5;
    }
    await workouts.insertWorkout(
      WorkoutsTableCompanion.insert(
        id: wid,
        startedAt: started,
        endedAt: Value(started.add(const Duration(minutes: 58))),
        totalVolumeKg: Value(totalVolumeKg),
        durationSeconds: const Value(3480),
      ),
      <WorkoutExercisesTableCompanion>[
        WorkoutExercisesTableCompanion.insert(
          id: '${wid}_e1',
          workoutId: wid,
          exerciseId: 'bench',
          orderIndex: 0,
        ),
        WorkoutExercisesTableCompanion.insert(
          id: '${wid}_e2',
          workoutId: wid,
          exerciseId: 'squat',
          orderIndex: 1,
        ),
      ],
      <WorkoutSetsTableCompanion>[
        for (var s = 0; s < 3; s++)
          WorkoutSetsTableCompanion.insert(
            id: '${wid}_e1_s$s',
            workoutExerciseId: '${wid}_e1',
            setIndex: s,
            weightKg: 80 + s * 5 - i.toDouble(),
            reps: 8 - s,
            isCompleted: const Value(true),
          ),
        for (var s = 0; s < 3; s++)
          WorkoutSetsTableCompanion.insert(
            id: '${wid}_e2_s$s',
            workoutExerciseId: '${wid}_e2',
            setIndex: s,
            weightKg: 100 + s * 10 - i.toDouble(),
            reps: 5,
            isCompleted: const Value(true),
          ),
      ],
    );
  }

  // A handful of lighter sessions in the *previous* quarter, so the
  // strength-change section has something to compare the current window
  // against instead of reporting every lift as new.
  for (var i = 0; i < 4; i++) {
    final DateTime started = now.subtract(Duration(days: 120 + i * 7));
    final String wid = 'old${i + 1}';
    var totalVolumeKg = 0.0;
    for (var s = 0; s < 3; s++) {
      totalVolumeKg += (65 + s * 5) * (8 - s);
      totalVolumeKg += (85 + s * 10) * 5;
    }
    await workouts.insertWorkout(
      WorkoutsTableCompanion.insert(
        id: wid,
        startedAt: started,
        endedAt: Value(started.add(const Duration(minutes: 55))),
        totalVolumeKg: Value(totalVolumeKg),
        durationSeconds: const Value(3300),
      ),
      <WorkoutExercisesTableCompanion>[
        WorkoutExercisesTableCompanion.insert(
          id: '${wid}_e1',
          workoutId: wid,
          exerciseId: 'bench',
          orderIndex: 0,
        ),
        WorkoutExercisesTableCompanion.insert(
          id: '${wid}_e2',
          workoutId: wid,
          exerciseId: 'squat',
          orderIndex: 1,
        ),
      ],
      <WorkoutSetsTableCompanion>[
        for (var s = 0; s < 3; s++)
          WorkoutSetsTableCompanion.insert(
            id: '${wid}_e1_s$s',
            workoutExerciseId: '${wid}_e1',
            setIndex: s,
            weightKg: 65 + s * 5,
            reps: 8 - s,
            isCompleted: const Value(true),
          ),
        for (var s = 0; s < 3; s++)
          WorkoutSetsTableCompanion.insert(
            id: '${wid}_e2_s$s',
            workoutExerciseId: '${wid}_e2',
            setIndex: s,
            weightKg: 85 + s * 10,
            reps: 5,
            isCompleted: const Value(true),
          ),
      ],
    );
  }

  final DateTime utc = now.toUtc();
  await programs.insertProgram(
    ProgramsTableCompanion.insert(
      id: 'p1',
      name: 'Upper / Lower Split',
      description: const Value('Four days a week, alternating focus'),
      splitType: const Value('upperLower'),
      createdAt: utc,
      updatedAt: utc,
      isBuiltIn: const Value(false),
    ),
    <ProgramDayInsert>[
      ProgramDayInsert(
        id: 'p1_day_0',
        dayName: 'Upper A',
        orderIndex: 0,
        template: TemplatesTableCompanion.insert(
          id: 'p1_tpl_a',
          name: 'Upper A',
          createdAt: utc,
          updatedAt: utc,
        ),
        exercises: <TemplateExercisesTableCompanion>[
          TemplateExercisesTableCompanion.insert(
            id: 'p1_tpl_a_e0',
            templateId: 'p1_tpl_a',
            exerciseId: 'bench',
            orderIndex: 0,
            targetSets: 4,
            targetReps: const Value('6-8'),
          ),
          TemplateExercisesTableCompanion.insert(
            id: 'p1_tpl_a_e1',
            templateId: 'p1_tpl_a',
            exerciseId: 'row',
            orderIndex: 1,
            targetSets: 3,
            targetReps: const Value('10'),
          ),
        ],
      ),
      ProgramDayInsert(
        id: 'p1_day_1',
        dayName: 'Lower A',
        orderIndex: 1,
        template: TemplatesTableCompanion.insert(
          id: 'p1_tpl_b',
          name: 'Lower A',
          createdAt: utc,
          updatedAt: utc,
        ),
        exercises: <TemplateExercisesTableCompanion>[
          TemplateExercisesTableCompanion.insert(
            id: 'p1_tpl_b_e0',
            templateId: 'p1_tpl_b',
            exerciseId: 'squat',
            orderIndex: 0,
            targetSets: 5,
            targetReps: const Value('5'),
          ),
        ],
      ),
    ],
  );

  for (var i = 0; i < 6; i++) {
    await metrics.upsert(
      BodyMetricsTableCompanion.insert(
        id: 'bm$i',
        date: now.subtract(Duration(days: i * 7)),
        weightKg: 82.5 + i * 0.4,
        bodyFatPercentage: Value(17.5 + i * 0.2),
      ),
    );
  }
}
