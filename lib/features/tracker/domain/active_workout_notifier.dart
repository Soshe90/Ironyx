import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error_reporting.dart';
import '../../../core/providers.dart';
import '../../../core/set_volume.dart';
import '../../../core/theme/app_spacing.dart';
import 'draft_editor_controller.dart';
import 'workout_draft.dart';

part 'active_workout_notifier.g.dart';

const _uuid = Uuid();

/// The longest a workout is taken to have lasted. Past it, the workout was
/// left open and finished later.
const Duration maxRecordedWorkoutDuration = Duration(hours: 6);

/// Seconds from [startedAt] to [endedAt], or null ("no duration") when that
/// cannot be the length of the workout: over [maxRecordedWorkoutDuration],
/// or negative after the device clock was set back.
///
/// Finishing a workout forgotten overnight used to save the night as
/// training: "14h 20m" on Home and in the history.
int? recordedDurationSeconds(DateTime startedAt, DateTime endedAt) {
  final Duration elapsed = endedAt.difference(startedAt);
  return elapsed.isNegative || elapsed > maxRecordedWorkoutDuration
      ? null
      : elapsed.inSeconds;
}

/// Owns the active workout draft and persists every mutation.
@Riverpod(keepAlive: true)
class ActiveWorkoutNotifier extends _$ActiveWorkoutNotifier
    implements DraftEditorController {
  static const _prefsKey = 'active_workout_draft';

  /// The draft most recently thrown away by [discardWithUndo], held only in
  /// memory and only until [_discardedExpiry] fires.
  WorkoutDraft? _discarded;
  Timer? _discardedExpiry;

  /// Every write to [_prefsKey] — including the removes in [discard] and
  /// [save] — is chained onto this so writes always land in the order they
  /// were requested. Without it, two independently-debounced set edits (or
  /// an edit racing a discard/save) could complete their platform-channel
  /// writes out of order and let a stale draft overwrite — or resurrect
  /// after — the newer state.
  Future<void> _writeQueue = Future<void>.value();

  Future<void> _enqueueWrite(Future<void> Function() write) {
    final scheduled = _writeQueue.then((_) => write());
    // Swallow so one failed write doesn't wedge every write after it.
    _writeQueue = scheduled.catchError((_) {});
    return scheduled;
  }

  @override
  WorkoutDraft? build() {
    // Dropping the copy too, not just the timer: a copy that outlives its
    // expiry would make a much later Undo resurrect an old workout.
    ref.onDispose(_forgetDiscarded);
    final encoded = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
    if (encoded == null) return null;
    try {
      return _decode(jsonDecode(encoded) as Map<String, dynamic>);
    } on Object {
      // A corrupt draft must not prevent the app from launching.
      return null;
    }
  }

  Future<void> start() async {
    state = WorkoutDraft(
      id: _uuid.v4(),
      startedAt: DateTime.now().toUtc(),
      exercises: const [],
    );
    await _persist();
  }

  /// Starts a workout preloaded from a day-template's exercises.
  ///
  /// Each template exercise becomes a [DraftExercise] with `targetSets`
  /// empty [DraftSet] rows so the user can start filling weights immediately.
  Future<void> startFromTemplate(List<TemplateExerciseInput> exercises) async {
    state = WorkoutDraft(
      id: _uuid.v4(),
      startedAt: DateTime.now().toUtc(),
      exercises: [
        for (final input in exercises)
          DraftExercise(
            id: _uuid.v4(),
            exerciseId: input.exerciseId,
            name: input.name,
            isTimeBased: input.isTimeBased,
            targetReps: input.targetReps,
            supersetGroupId: input.supersetGroupId,
            sets: [
              for (var i = 0;
                  i < (input.targetSets < 1 ? 1 : input.targetSets);
                  i++)
                DraftSet(id: _uuid.v4()),
            ],
          ),
      ],
    );
    await _persist();
  }

  Future<void> discard() async {
    _forgetDiscarded();
    state = null;
    await _persist();
  }

  /// Discards the draft now, keeping an in-memory copy that [undoDiscard]
  /// can restore for [AppDuration.undoWindow].
  ///
  /// The discard used to be *deferred* instead: the draft stayed live until
  /// a timer fired. Every screen kept showing "Workout in progress" for
  /// that window, opening it silently cancelled the discard, and killing
  /// the app inside the window kept the draft for good. Discarding at once
  /// makes what the user sees match what they chose; undo is the exception
  /// rather than the default.
  Future<void> discardWithUndo() async {
    final WorkoutDraft? draft = state;
    if (draft == null) return;
    _forgetDiscarded();
    _discarded = draft;
    _discardedExpiry = Timer(AppDuration.undoWindow, _forgetDiscarded);
    state = null;
    await _persist();
  }

  /// Restores the draft from the last [discardWithUndo], if the window is
  /// still open and no other workout has started since. Returns whether it
  /// restored anything, so a stale Undo button can do nothing at all
  /// instead of opening (and thereby starting) a new empty workout.
  Future<bool> undoDiscard() async {
    final WorkoutDraft? draft = _discarded;
    if (draft == null || state != null) return false;
    _forgetDiscarded();
    state = draft;
    await _persist();
    return true;
  }

  void _forgetDiscarded() {
    _discardedExpiry?.cancel();
    _discardedExpiry = null;
    _discarded = null;
  }

  /// Drops a restored draft whose workout is already saved. Run once at
  /// launch.
  ///
  /// Saving commits the workout to the database, then removes the draft
  /// from preferences: two stores, no shared transaction. An app stopped
  /// between the two came back with the saved workout open again, and its
  /// Finish failed on the id that was already taken. Dropping it is safe:
  /// the database holds that workout as it was finished.
  Future<void> dropIfAlreadySaved() async {
    final WorkoutDraft? draft = state;
    if (draft == null) return;
    try {
      final bool saved =
          await ref.read(workoutDaoProvider).workoutExists(draft.id);
      if (!saved || !ref.mounted || state?.id != draft.id) return;
      _forgetDiscarded();
      state = null;
      await _persist();
    } catch (error, stackTrace) {
      // A launch check: a failure leaves the draft as it was, and Finish
      // makes the same check again.
      reportError(error, stackTrace, context: 'dropIfAlreadySaved');
    }
  }

  /// The commit [save] is running, shared with any call made meanwhile.
  Future<void>? _saveInFlight;

  /// Commits the draft and nested rows in one database transaction.
  /// The draft is cleared only after the transaction succeeds.
  ///
  /// A call made while a save is running waits for that save rather than
  /// inserting the same workout id a second time, which would fail and
  /// report a workout that was in fact saved as "couldn't save".
  Future<void> save() =>
      _saveInFlight ??= _save().whenComplete(() => _saveInFlight = null);

  Future<void> _save() async {
    final draft = state;
    if (draft == null || draft.exercises.isEmpty) return;

    // Already saved: the app stopped after the commit and before the draft
    // was removed, so the saved workout came back as an open one, and every
    // Finish failed on its id. It is saved; only the draft needs to go.
    if (await ref.read(workoutDaoProvider).workoutExists(draft.id)) {
      if (state?.id == draft.id) {
        state = null;
        await _persist();
      }
      return;
    }

    final endedAt = DateTime.now().toUtc();
    final durationSeconds = recordedDurationSeconds(draft.startedAt, endedAt);
    final workoutExercises = <WorkoutExercisesTableCompanion>[];
    final workoutSets = <WorkoutSetsTableCompanion>[];
    var totalVolumeKg = 0.0;

    for (var exerciseIndex = 0;
        exerciseIndex < draft.exercises.length;
        exerciseIndex++) {
      final exercise = draft.exercises[exerciseIndex];
      workoutExercises.add(
        WorkoutExercisesTableCompanion.insert(
          id: exercise.id,
          workoutId: draft.id,
          exerciseId: exercise.exerciseId,
          orderIndex: exerciseIndex,
          isWarmup: Value(exercise.isWarmup),
          supersetGroupId: Value(exercise.supersetGroupId),
        ),
      );
      for (var setIndex = 0; setIndex < exercise.sets.length; setIndex++) {
        final set = exercise.sets[setIndex];
        workoutSets.add(
          WorkoutSetsTableCompanion.insert(
            id: set.id,
            workoutExerciseId: exercise.id,
            setIndex: setIndex,
            weightKg: set.weightKg,
            reps: set.reps,
            rpeTimes10: Value(set.rpeTimes10),
            restSeconds: Value(set.restSeconds),
            durationSeconds: Value(set.durationSeconds),
            isCompleted: Value(set.isCompleted),
            isWarmup: Value(set.isWarmup || exercise.isWarmup),
          ),
        );
        if (set.isCompleted && !set.isWarmup && !exercise.isWarmup) {
          totalVolumeKg += setVolumeKg(set.weightKg, set.reps);
        }
      }
    }

    await ref.read(workoutDaoProvider).insertWorkout(
          WorkoutsTableCompanion.insert(
            id: draft.id,
            startedAt: draft.startedAt,
            endedAt: Value(endedAt),
            totalVolumeKg: Value(totalVolumeKg),
            durationSeconds: Value(durationSeconds),
          ),
          workoutExercises,
          workoutSets,
        );
    state = null;
    await _persist();
  }

  @override
  Future<void> addExercise({
    required String exerciseId,
    required String name,
    bool isTimeBased = false,
  }) async {
    final draft = state;
    if (draft == null) return;
    state = draft.copyWith(
      exercises: [
        ...draft.exercises,
        DraftExercise(
          id: _uuid.v4(),
          exerciseId: exerciseId,
          name: name,
          isTimeBased: isTimeBased,
          sets: [DraftSet(id: _uuid.v4())],
        ),
      ],
    );
    await _persist();
  }

  @override
  Future<void> removeExercise(String exerciseId) async {
    final draft = state;
    if (draft == null) return;
    state = draft.copyWith(
      exercises: draft.exercises.where((e) => e.id != exerciseId).toList(),
    );
    await _persist();
  }

  @override
  Future<void> restoreExercise(DraftExercise exercise, int index) async {
    final draft = state;
    if (draft == null || draft.exercises.any((e) => e.id == exercise.id)) {
      return;
    }
    final exercises = [...draft.exercises]
      ..insert(index.clamp(0, draft.exercises.length), exercise);
    state = draft.copyWith(exercises: exercises);
    await _persist();
  }

  @override
  Future<void> reorderExercise(String exerciseId, int newIndex) async {
    final draft = state;
    if (draft == null) return;
    final oldIndex = draft.exercises.indexWhere((e) => e.id == exerciseId);
    if (oldIndex < 0 || newIndex < 0 || newIndex >= draft.exercises.length) {
      return;
    }
    final exercises = [...draft.exercises];
    final exercise = exercises.removeAt(oldIndex);
    final targetIndex =
        newIndex > exercises.length ? exercises.length : newIndex;
    exercises.insert(targetIndex, exercise);
    state = draft.copyWith(exercises: exercises);
    await _persist();
  }

  @override
  Future<void> groupWithPrevious(String exerciseId) async {
    final draft = state;
    if (draft == null) return;
    final index = draft.exercises.indexWhere((e) => e.id == exerciseId);
    if (index <= 0) return;
    final previous = draft.exercises[index - 1];
    final current = draft.exercises[index];
    if (previous.supersetGroupId != null &&
        previous.supersetGroupId == current.supersetGroupId) {
      return;
    }
    final groupId = previous.supersetGroupId ?? _uuid.v4();
    state = draft.copyWith(
      exercises: [
        for (final exercise in draft.exercises)
          if (exercise.id == previous.id)
            exercise.copyWith(supersetGroupId: groupId)
          else if (exercise.id == current.id)
            exercise.copyWith(supersetGroupId: groupId)
          else
            exercise,
      ],
    );
    await _persist();
  }

  @override
  Future<void> ungroupFromSuperset(String exerciseId) async {
    final draft = state;
    if (draft == null) return;
    final index = draft.exercises.indexWhere((e) => e.id == exerciseId);
    if (index < 0) return;
    final current = draft.exercises[index];
    if (current.supersetGroupId == null) return;
    final groupId = current.supersetGroupId!;
    final withoutCurrent = draft.exercises
        .map((e) => e.id == current.id ? e.copyWith(supersetGroupId: null) : e)
        .toList();
    final remaining =
        withoutCurrent.where((e) => e.supersetGroupId == groupId).toList();
    state = draft.copyWith(
      exercises: remaining.length != 1
          ? withoutCurrent
          : [
              for (final exercise in withoutCurrent)
                if (exercise.supersetGroupId == groupId)
                  exercise.copyWith(supersetGroupId: null)
                else
                  exercise,
            ],
    );
    await _persist();
  }

  @override
  Future<void> addSet(String exerciseId) async {
    await _updateExercise(
      exerciseId,
      (exercise) => exercise.copyWith(
        sets: [...exercise.sets, DraftSet(id: _uuid.v4())],
      ),
    );
  }

  @override
  Future<void> duplicateSet(String exerciseId, String setId) async {
    await _updateExercise(exerciseId, (exercise) {
      final index = exercise.sets.indexWhere((set) => set.id == setId);
      if (index < 0) return exercise;
      final source = exercise.sets[index];
      final copy = source.copyWith(id: _uuid.v4());
      final sets = [...exercise.sets]..insert(index + 1, copy);
      return exercise.copyWith(sets: sets);
    });
  }

  @override
  Future<void> removeSet(String exerciseId, String setId) async {
    await _updateExercise(exerciseId, (exercise) {
      if (exercise.sets.length <= 1) return exercise;
      return exercise.copyWith(
        sets: exercise.sets.where((set) => set.id != setId).toList(),
      );
    });
  }

  @override
  Future<void> updateSet(
    String exerciseId,
    String setId, {
    double? weightKg,
    int? reps,
    bool? isCompleted,
    bool? isWarmup,
    int? rpeTimes10,
    int? restSeconds,
    int? durationSeconds,
  }) async {
    await _updateExercise(
      exerciseId,
      (exercise) => exercise.copyWith(
        sets: exercise.sets.map((set) {
          if (set.id != setId) return set;
          return set.copyWith(
            weightKg: weightKg ?? set.weightKg,
            reps: reps ?? set.reps,
            isCompleted: isCompleted ?? set.isCompleted,
            isWarmup: isWarmup ?? set.isWarmup,
            rpeTimes10: rpeTimes10 ?? set.rpeTimes10,
            restSeconds: restSeconds ?? set.restSeconds,
            durationSeconds: durationSeconds ?? set.durationSeconds,
          );
        }).toList(),
      ),
    );
  }

  @override
  Future<void> replaceSetDetails(
    String exerciseId,
    String setId, {
    required int? rpeTimes10,
    required int? restSeconds,
  }) async {
    await _updateExercise(
      exerciseId,
      (exercise) => exercise.copyWith(
        sets: exercise.sets
            .map(
              (set) => set.id == setId
                  ? set.copyWith(
                      rpeTimes10: rpeTimes10,
                      restSeconds: restSeconds,
                    )
                  : set,
            )
            .toList(),
      ),
    );
  }

  Future<void> _updateExercise(
    String exerciseId,
    DraftExercise Function(DraftExercise) update,
  ) async {
    final draft = state;
    if (draft == null) return;
    state = draft.copyWith(
      exercises: draft.exercises
          .map(
            (exercise) =>
                exercise.id == exerciseId ? update(exercise) : exercise,
          )
          .toList(),
    );
    await _persist();
  }

  // Reads `state` only once the write actually runs (inside the queued
  // closure), not when `_persist` is called — otherwise a write queued
  // earlier but executed later would flush an already-stale snapshot.
  Future<void> _persist() => _enqueueWrite(() async {
        final draft = state;
        final prefs = ref.read(sharedPreferencesProvider);
        if (draft == null) {
          await prefs.remove(_prefsKey);
        } else {
          await prefs.setString(_prefsKey, jsonEncode(_encode(draft)));
        }
      });

  Map<String, dynamic> _encode(WorkoutDraft draft) => {
        'id': draft.id,
        'startedAt': draft.startedAt.toIso8601String(),
        'exercises': draft.exercises
            .map(
              (exercise) => {
                'id': exercise.id,
                'exerciseId': exercise.exerciseId,
                'name': exercise.name,
                'isWarmup': exercise.isWarmup,
                'isTimeBased': exercise.isTimeBased,
                'supersetGroupId': exercise.supersetGroupId,
                'targetReps': exercise.targetReps,
                'sets': exercise.sets
                    .map(
                      (set) => {
                        'id': set.id,
                        'weightKg': set.weightKg,
                        'reps': set.reps,
                        'isCompleted': set.isCompleted,
                        'isWarmup': set.isWarmup,
                        'rpeTimes10': set.rpeTimes10,
                        'restSeconds': set.restSeconds,
                        'durationSeconds': set.durationSeconds,
                      },
                    )
                    .toList(),
              },
            )
            .toList(),
      };

  WorkoutDraft _decode(Map<String, dynamic> json) => WorkoutDraft(
        id: json['id'] as String,
        startedAt: DateTime.parse(json['startedAt'] as String),
        exercises: (json['exercises'] as List<dynamic>).map((item) {
          final exercise = item as Map<String, dynamic>;
          return DraftExercise(
            id: exercise['id'] as String,
            exerciseId: exercise['exerciseId'] as String,
            name: exercise['name'] as String,
            isWarmup: exercise['isWarmup'] as bool? ?? false,
            isTimeBased: exercise['isTimeBased'] as bool? ?? false,
            supersetGroupId: exercise['supersetGroupId'] as String?,
            targetReps: exercise['targetReps'] as String?,
            sets: (exercise['sets'] as List<dynamic>).map((item) {
              final set = item as Map<String, dynamic>;
              return DraftSet(
                id: set['id'] as String,
                weightKg: (set['weightKg'] as num?)?.toDouble() ?? 0,
                reps: set['reps'] as int? ?? 0,
                isCompleted: set['isCompleted'] as bool? ?? false,
                isWarmup: set['isWarmup'] as bool? ?? false,
                rpeTimes10: set['rpeTimes10'] as int?,
                restSeconds: set['restSeconds'] as int?,
                durationSeconds: set['durationSeconds'] as int?,
              );
            }).toList(),
          );
        }).toList(),
      );
}
