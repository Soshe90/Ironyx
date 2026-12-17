import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables/exercises.dart';
import '../../../core/error_reporting.dart';
import '../../../core/formatters/unit_formatters.dart';
import '../../../core/formatters/weight_unit_controller.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/router/routes.dart';
import '../../../core/set_volume.dart';
import '../../../core/superset_grouping.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/drop_focus.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/stat_strip.dart';
import '../../../core/widgets/sticky_action_bar.dart';
import '../../library/presentation/exercise_picker_sheet.dart';
import '../domain/active_workout_notifier.dart';
import '../domain/rest_countdown.dart';
import '../domain/workout_draft.dart';
import 'widgets/draft_editor_widgets.dart';
import 'widgets/rest_timer_bar.dart';

/// Root-level active-workout session (ADR-3): the bottom bar is hidden here
/// by design, so a mistaken tap on another tab mid-set can't happen.
///
/// Optimised for use mid-set: the running clock and session totals stay
/// pinned at the top, and "Finish" lives in a fixed bottom bar rather than
/// at the end of the scroll, so neither is more than one tap away no matter
/// how many exercises have been logged.
class ActiveWorkoutPage extends ConsumerStatefulWidget {
  const ActiveWorkoutPage({super.key});

  @override
  ConsumerState<ActiveWorkoutPage> createState() => _ActiveWorkoutPageState();
}

class _ActiveWorkoutPageState extends ConsumerState<ActiveWorkoutPage> {
  /// Set once a discard is confirmed. The draft is cleared while this page
  /// is still animating out; drawing the last draft until it is gone avoids
  /// flashing the loading spinner on the way out.
  bool _closing = false;
  WorkoutDraft? _lastDraft;

  /// True while Finish is committing. The button is disabled meanwhile: a
  /// second tap would otherwise run the success path twice and pop a second
  /// route, taking the user off the screen they came from.
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Riverpod forbids modifying a provider mid-build (initState counts),
    // so the first mutation is deferred to right after this frame.
    Future.microtask(() {
      if (!mounted) return;
      if (ref.read(activeWorkoutProvider) == null) {
        // Reached directly (e.g. from the Dashboard banner) without a draft.
        unawaited(ref.read(activeWorkoutProvider.notifier).start());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final WorkoutDraft? live = ref.watch(activeWorkoutProvider);
    if (live != null) _lastDraft = live;
    final WorkoutDraft? draft = live ?? (_closing ? _lastDraft : null);
    final ActiveWorkoutNotifier notifier =
        ref.read(activeWorkoutProvider.notifier);

    if (draft == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final bool hasExercises = draft.exercises.isNotEmpty;
    final List<String?> supersetLabelsForDraft = supersetLabels(
      [for (final DraftExercise e in draft.exercises) e.supersetGroupId],
    );

    return Scaffold(
      appBar: AppBar(
        // Leaving keeps the draft running (Home offers Resume), so this is
        // a "minimise" chevron. A close ✕ next to a bin read as two ways to
        // throw the workout away; discarding now lives in the menu.
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          tooltip: l10n.activeWorkoutMinimise,
          onPressed: () => context.pop(),
        ),
        title: _SessionClock(startedAt: draft.startedAt),
        actions: <Widget>[
          PopupMenuButton<_WorkoutAction>(
            onOpened: dropFocus,
            tooltip: l10n.activeWorkoutOptions,
            onSelected: (_WorkoutAction action) => switch (action) {
              _WorkoutAction.discard => _confirmDiscard(context, notifier),
            },
            itemBuilder: (BuildContext context) =>
                <PopupMenuEntry<_WorkoutAction>>[
              PopupMenuItem<_WorkoutAction>(
                value: _WorkoutAction.discard,
                child: ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    l10n.activeWorkoutDiscardTooltip,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            const RestTimerBar(),
            Expanded(
              child: PageBody(
                gutter: false,
                child: CustomScrollView(
                  slivers: <Widget>[
                    SliverPadding(
                      padding: context.sliverGutter.copyWith(
                        top: AppSpacing.sm,
                        bottom: AppSpacing.lg,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _SessionTotals(draft: draft),
                      ),
                    ),
                    if (!hasExercises)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: Icons.fitness_center_outlined,
                          title: l10n.activeWorkoutAddFirstExercise,
                          message: l10n.activeWorkoutAddFirstExerciseMessage,
                          actionLabel: l10n.workoutAddExercise,
                          onAction: () => _addExercise(context, notifier),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: context.sliverGutter,
                        sliver: SliverReorderableList(
                          itemCount: draft.exercises.length,
                          onReorderItem: (int oldIndex, int newIndex) {
                            unawaited(notifier.reorderExercise(
                              draft.exercises[oldIndex].id,
                              newIndex,
                            ));
                          },
                          itemBuilder: (BuildContext context, int index) {
                            final DraftExercise exercise =
                                draft.exercises[index];
                            final bool isInSuperset =
                                supersetLabelsForDraft[index] != null;
                            final bool canGroupWithPrevious = index > 0 &&
                                !(exercise.supersetGroupId != null &&
                                    exercise.supersetGroupId ==
                                        draft.exercises[index - 1]
                                            .supersetGroupId);
                            return ExerciseDraftCard(
                              key: ValueKey<String>(exercise.id),
                              showPreviousPerformance: true,
                              exercise: exercise,
                              controller: notifier,
                              position: index + 1,
                              dragHandleIndex: index,
                              supersetLabel: supersetLabelsForDraft[index],
                              isInSuperset: isInSuperset,
                              canGroupWithPrevious: canGroupWithPrevious,
                            );
                          },
                        ),
                      ),
                    if (hasExercises)
                      SliverPadding(
                        padding: context.sliverGutter.copyWith(
                          bottom: AppSpacing.xl,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: OutlinedButton.icon(
                            onPressed: () => _addExercise(context, notifier),
                            icon: const Icon(Icons.add),
                            label: Text(l10n.workoutAddExercise),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: StickyActionBar(
        child: FilledButton.icon(
          onPressed:
              hasExercises && !_saving ? () => _save(context, notifier) : null,
          icon: const Icon(Icons.check),
          label: Text(l10n.activeWorkoutFinish),
        ),
      ),
    );
  }

  Future<void> _addExercise(
    BuildContext context,
    ActiveWorkoutNotifier notifier,
  ) async {
    dropFocus();
    final exercise = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ExercisePickerSheet(),
    );
    if (exercise != null) {
      await notifier.addExercise(
        exerciseId: exercise.id,
        name: exercise.name,
        isTimeBased: exercise.isTimeBased,
      );
    }
  }

  Future<void> _save(
    BuildContext context,
    ActiveWorkoutNotifier notifier,
  ) async {
    if (_saving) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _saving = true);
    try {
      await commitPendingSetEdits();
      if (!context.mounted || !await _readyToFinish(context, notifier)) return;
      await notifier.save();
      ref.read(restCountdownControllerProvider.notifier).stop();
      if (!context.mounted) return;
      // Any "removed · Undo" goes with the workout it was about.
      final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
      context.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.activeWorkoutSaved)));
    } on Object catch (error, stackTrace) {
      // The raw exception goes to the reporter, never the screen — a SQLite
      // constraint message means nothing to a user mid-workout, and could
      // echo back data they typed.
      reportError(error, stackTrace, context: 'ActiveWorkoutPage.save');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.activeWorkoutSaveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Whether the workout can be finished as it stands, asking when it looks
  /// like a slip.
  ///
  /// Finish saved anything: reps typed and not ticked were left out of the
  /// volume and the records without a word, and a workout with nothing done
  /// was saved as "0 sets" and counted as one.
  Future<bool> _readyToFinish(
    BuildContext context,
    ActiveWorkoutNotifier notifier,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final WorkoutDraft? draft = ref.read(activeWorkoutProvider);
    if (draft == null) return true;
    final bool anyDone = draft.exercises.any(
      (DraftExercise e) =>
          e.sets.any((DraftSet s) => s.isCompleted && s.hasWork),
    );
    final List<(String, String)> unticked = <(String, String)>[
      for (final DraftExercise e in draft.exercises)
        for (final DraftSet s in e.sets)
          if (!s.isCompleted && s.hasWork) (e.id, s.id),
    ];
    if (unticked.isEmpty) {
      if (anyDone) return true;
      await showDialog<void>(
        context: context,
        builder: (BuildContext context) => AlertDialog(
          title: Text(l10n.finishNothingDoneTitle),
          content: Text(l10n.finishNothingDoneBody),
          actions: <Widget>[
            FilledButton.tonal(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.actionGotIt),
            ),
          ],
        ),
      );
      return false;
    }
    final _Unticked? choice = await showDialog<_Unticked>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.finishUntickedTitle(unticked.length)),
        content: Text(l10n.finishUntickedBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.actionCancel),
          ),
          // Without them there would be nothing left to save.
          if (anyDone)
            TextButton(
              onPressed: () => Navigator.pop(context, _Unticked.leaveOut),
              child: Text(l10n.finishWithout),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _Unticked.tick),
            child: Text(l10n.finishTickAll),
          ),
        ],
      ),
    );
    if (choice == _Unticked.tick) {
      for (final (String exerciseId, String setId) in unticked) {
        await notifier.updateSet(exerciseId, setId, isCompleted: true);
      }
    }
    return choice != null;
  }

  Future<void> _confirmDiscard(
    BuildContext context,
    ActiveWorkoutNotifier notifier,
  ) async {
    final AppLocalizations l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.activeWorkoutDiscardTitle),
        content: Text(l10n.activeWorkoutDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.activeWorkoutDiscardAction),
          ),
        ],
      ),
    );
    if (discard != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context)..clearSnackBars();
    final router = GoRouter.of(context);
    setState(() => _closing = true);
    context.pop();
    ref.read(restCountdownControllerProvider.notifier).stop();
    await notifier.discardWithUndo();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.activeWorkoutDiscarded),
        duration: AppDuration.undoWindow,
        // Flutter now defaults a snackbar with an action to persisting
        // until dismissed (`persist ?? action != null`, checked on 3.47),
        // which left this one and its Undo on screen indefinitely. It must
        // go when the undo window closes.
        persist: false,
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () async {
            // Only reopen what was actually restored. Opening the screen
            // with no draft starts a new one, which is how a late Undo
            // used to bring back a workout the user had discarded.
            if (await notifier.undoDiscard()) {
              unawaited(router.pushNamed(Routes.activeWorkoutName));
            }
          },
        ),
      ),
    );
  }
}

/// Running session duration, ticking once a second.
///
/// Tabular figures keep the title from shifting as the digits roll over.
class _SessionClock extends StatefulWidget {
  const _SessionClock({required this.startedAt});

  final DateTime startedAt;

  @override
  State<_SessionClock> createState() => _SessionClockState();
}

class _SessionClockState extends State<_SessionClock> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Duration elapsed =
        DateTime.now().toUtc().difference(widget.startedAt.toUtc());
    final String text =
        UnitFormatters.duration(elapsed.isNegative ? Duration.zero : elapsed);

    return Semantics(
      label: context.l10n.activeWorkoutElapsedSemantic(text),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.fiber_manual_record,
              size: 10,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              text,
              style: AppTypography.numeric(
                theme.textTheme.titleLarge ?? const TextStyle(),
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live session totals. Answers "how much have I done so far" without the
/// user having to scroll back through the exercise list and add it up.
class _SessionTotals extends ConsumerWidget {
  const _SessionTotals({required this.draft});

  final WorkoutDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);

    // Counts working sets only, matching the rule
    // `ActiveWorkoutNotifier.save` uses for the persisted
    // `totalVolumeKg`. If this counted warm-ups, the total shown while
    // training would not match the total on the saved workout.
    int completedSets = 0;
    double volumeKg = 0;
    for (final DraftExercise exercise in draft.exercises) {
      for (final DraftSet set in exercise.sets) {
        if (!set.isCompleted || set.isWarmup || exercise.isWarmup) continue;
        completedSets++;
        volumeKg += setVolumeKg(set.weightKg, set.reps);
      }
    }

    return StatStrip(
      stats: <Stat>[
        Stat(
          label: context.l10n.statVolume,
          value: UnitFormatters.volume(volumeKg, unit, context.l10n),
          emphasis: true,
        ),
        Stat(label: context.l10n.statSets, value: '$completedSets'),
        Stat(
          label: context.l10n.statExercises,
          value: '${draft.exercises.length}',
        ),
      ],
    );
  }
}

enum _WorkoutAction { discard }

/// What to do with sets filled in but not ticked when finishing.
enum _Unticked { tick, leaveOut }
