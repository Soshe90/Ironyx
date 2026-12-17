import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/tables/exercises.dart';
import '../../../core/error_reporting.dart';
import '../../../core/formatters/date_formatters.dart';
import '../../../core/formatters/number_input.dart';
import '../../../core/formatters/unit_formatters.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/services/clock.dart';
import '../../../core/superset_grouping.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/drop_focus.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/sticky_action_bar.dart';
import '../../library/presentation/exercise_picker_sheet.dart';
import '../domain/active_workout_notifier.dart';
import '../domain/edit_workout_notifier.dart';
import '../domain/workout_draft.dart';
import 'widgets/draft_editor_widgets.dart';

/// Edits a saved workout: when it was, how long it lasted, its exercises and
/// its sets. Every change is saved as it is made, so the button says Done.
class WorkoutEditPage extends ConsumerWidget {
  const WorkoutEditPage({required this.workoutId, super.key});

  final String workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final provider = editWorkoutProvider(workoutId);
    final draftAsync = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    final AppBar appBar = AppBar(title: Text(l10n.workoutEditTitle));
    return draftAsync.when(
      data: (draft) => _EditWorkoutBody(
        appBar: appBar,
        draft: draft,
        notifier: notifier,
      ),
      loading: () => Scaffold(
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: appBar,
        body: ErrorView(
          title: l10n.workoutLoadFailed,
          details: error.toString(),
          onRetry: () => ref.invalidate(provider),
        ),
      ),
    );
  }
}

class _EditWorkoutBody extends StatefulWidget {
  const _EditWorkoutBody({
    required this.appBar,
    required this.draft,
    required this.notifier,
  });

  final AppBar appBar;

  final WorkoutDraft draft;
  final EditWorkoutNotifier notifier;

  @override
  State<_EditWorkoutBody> createState() => _EditWorkoutBodyState();
}

class _EditWorkoutBodyState extends State<_EditWorkoutBody> {
  /// True while Done is committing; the button is disabled so a
  /// second tap cannot pop a second route (same as the live session).
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final WorkoutDraft draft = widget.draft;
    final EditWorkoutNotifier notifier = widget.notifier;
    final AppLocalizations l10n = context.l10n;
    final bool hasExercises = draft.exercises.isNotEmpty;
    final List<String?> supersetLabelsForDraft = supersetLabels(
      [for (final DraftExercise e in draft.exercises) e.supersetGroupId],
    );

    return PopScope<Object?>(
      // "Exercise removed · Undo" acts on this page's editor, which is gone
      // once the page is.
      onPopInvokedWithResult: (bool didPop, _) {
        if (didPop) ScaffoldMessenger.of(context).clearSnackBars();
      },
      child: Scaffold(
        appBar: widget.appBar,
        body: PageBody(
          gutter: false,
          child: CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: context.sliverGutter.copyWith(top: AppSpacing.sm),
                sliver: SliverToBoxAdapter(
                  child: _TimeRows(draft: draft, notifier: notifier),
                ),
              ),
              if (!hasExercises)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyState(
                    icon: Icons.fitness_center_outlined,
                    title: l10n.workoutNoExercisesLeft,
                    message: l10n.workoutNoExercisesLeftMessage,
                    actionLabel: l10n.workoutAddExercise,
                    onAction: () => _addExercise(context, notifier),
                  ),
                )
              else ...<Widget>[
                SliverPadding(
                  padding: context.sliverGutter.copyWith(top: AppSpacing.lg),
                  sliver: SliverReorderableList(
                    itemCount: draft.exercises.length,
                    onReorderItem: (int oldIndex, int newIndex) {
                      notifier.reorderExercise(
                        draft.exercises[oldIndex].id,
                        newIndex,
                      );
                    },
                    itemBuilder: (context, index) {
                      final exercise = draft.exercises[index];
                      final bool isInSuperset =
                          supersetLabelsForDraft[index] != null;
                      final bool canGroupWithPrevious = index > 0 &&
                          !(exercise.supersetGroupId != null &&
                              exercise.supersetGroupId ==
                                  draft.exercises[index - 1].supersetGroupId);
                      return ExerciseDraftCard(
                        key: ValueKey<String>(exercise.id),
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
                SliverPadding(
                  padding: context.sliverGutter.copyWith(bottom: AppSpacing.xl),
                  sliver: SliverToBoxAdapter(
                    child: OutlinedButton.icon(
                      onPressed: () => _addExercise(context, notifier),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.workoutAddExercise),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // The bottom bar, not the end of the body: a snackbar sits above
        // it, where over the body "Undo" covered Done.
        bottomNavigationBar: StickyActionBar(
          child: FilledButton.icon(
            onPressed: hasExercises && !_saving
                ? () => _save(context, notifier)
                : null,
            icon: const Icon(Icons.check),
            label: Text(l10n.actionDone),
          ),
        ),
      ),
    );
  }

  Future<void> _addExercise(
    BuildContext context,
    EditWorkoutNotifier notifier,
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

  Future<void> _save(BuildContext context, EditWorkoutNotifier notifier) async {
    if (_saving) return;
    final AppLocalizations l10n = context.l10n;
    setState(() => _saving = true);
    try {
      await commitPendingSetEdits();
      await notifier.save();
      if (!context.mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.workoutUpdated)));
    } on Object catch (error, stackTrace) {
      // Reported, not shown: a raw SQLite message means nothing to the user
      // and can echo back data they typed (same rule as the live session).
      reportError(error, stackTrace, context: 'WorkoutEditPage.save');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.workoutSaveChangesFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

/// "Started" and "Duration" of the workout being edited, each opening its
/// own editor. A workout logged late, or imported with only its date, could
/// not be corrected before.
class _TimeRows extends ConsumerWidget {
  const _TimeRows({required this.draft, required this.notifier});

  final WorkoutDraft draft;
  final EditWorkoutNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final DateFormatters dates = DateFormatters.of(context);
    final DateTime startedAt = draft.startedAt.toLocal();
    return Column(
      children: <Widget>[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_outlined),
          title: Text(l10n.workoutEditStarted),
          subtitle: Text(
            l10n.workoutDateTime(
              dates.full(startedAt),
              draft.hasRecordedTime
                  ? dates.time(startedAt)
                  : l10n.trackerImportedWorkout,
            ),
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _pickStart(context, ref.read(clockProvider)),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule_outlined),
          title: Text(l10n.statDuration),
          subtitle: Text(
            draft.durationSeconds == null
                ? l10n.trackerNoDuration
                : UnitFormatters.durationShort(
                    Duration(seconds: draft.durationSeconds!),
                    l10n,
                  ),
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            dropFocus();
            final ({int? minutes})? result = await showDialog<({int? minutes})>(
              context: context,
              builder: (_) => _DurationDialog(seconds: draft.durationSeconds),
            );
            if (result == null) return;
            notifier.setDuration(
              result.minutes == null
                  ? null
                  : Duration(minutes: result.minutes!),
            );
          },
        ),
      ],
    );
  }

  /// The date, then the time. Neither can lie ahead: the app keeps no
  /// planned workouts, and one dated tomorrow would be left out of the week.
  Future<void> _pickStart(
    BuildContext context,
    DateTime Function() clock,
  ) async {
    dropFocus();
    final DateTime was = draft.startedAt.toLocal();
    final DateTime now = clock();
    final DateTime? day = await showDatePicker(
      context: context,
      initialDate: was.isAfter(now) ? now : was,
      firstDate: DateTime(was.year < 2000 ? was.year : 2000),
      lastDate: now,
    );
    if (day == null || !context.mounted) return;
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(was),
    );
    if (time == null || !context.mounted) return;
    final DateTime start =
        DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (start.isAfter(clock())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.workoutEditTimeInFuture)),
      );
      return;
    }
    notifier.setStartedAt(start);
  }
}

/// Asks for a length in whole minutes. Pops with the answer, null minutes
/// for an emptied field, or with nothing when cancelled.
class _DurationDialog extends StatefulWidget {
  const _DurationDialog({required this.seconds});

  final int? seconds;

  @override
  State<_DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<_DurationDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.seconds == null
        ? ''
        : '${Duration(seconds: widget.seconds!).inMinutes}',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String text = _controller.text.trim();
    final int? minutes = parseIntegerInput(text);
    final int max = maxRecordedWorkoutDuration.inMinutes;
    if (text.isNotEmpty && (minutes == null || minutes < 1 || minutes > max)) {
      setState(() => _error = context.l10n.workoutDurationInvalid(max));
      return;
    }
    Navigator.pop(context, (minutes: minutes));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(context.l10n.statDuration),
        scrollable: true,
        content: TextField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: const <TextInputFormatter>[
            NumberInputFormatter.integer(),
          ],
          decoration: InputDecoration(
            labelText: context.l10n.workoutDurationField,
            errorText: _error,
            errorMaxLines: 3,
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _save(),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: _save,
            child: Text(context.l10n.actionSave),
          ),
        ],
      );
}
