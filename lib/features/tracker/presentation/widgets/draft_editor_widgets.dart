import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/daos/workout_dao.dart';
import '../../../../core/database/database_providers.dart';
import '../../../../core/formatters/date_formatters.dart';
import '../../../../core/formatters/number_input.dart';
import '../../../../core/formatters/unit_formatters.dart';
import '../../../../core/formatters/weight_unit_controller.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/haptics_service.dart';
import '../../../../core/set_volume.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/drop_focus.dart';
import '../../../library/domain/exercise_catalogue_l10n.dart';
import '../../../library/presentation/widgets/exercise_detail_sheet.dart';
import '../../../timer/domain/timer_settings_controller.dart';
import '../../domain/draft_editor_controller.dart';
import '../../domain/rest_countdown.dart';
import '../../domain/workout_draft.dart';

/// Largest weight, in kilograms, a set row will accept. Guards against a
/// fat-fingered entry silently poisoning volume totals.
const double _maxWeightKg = 1000;
const int _maxReps = 100;

/// Longest hold, in seconds, a time-based set row will accept (30 minutes).
const int _maxDurationSeconds = 1800;

/// Bounds of the "RPE and rest time" dialog. The RPE range is the scale
/// itself; an hour is longer than any rest worth logging.
const double _minRpe = 1;
const double _maxRpe = 10;
const int _maxRestSeconds = 3600;

/// One exercise within a draft, with its sets. Shared by the active-session
/// screen and the edit screen — both back it with a [DraftEditorController].
///
/// Laid out as a small table: a header row names the columns once, so the
/// set rows below carry no per-field labels and stay scannable mid-set.
class ExerciseDraftCard extends ConsumerWidget {
  const ExerciseDraftCard({
    required this.exercise,
    required this.controller,
    this.position,
    this.dragHandleIndex,
    this.supersetLabel,
    this.isInSuperset = false,
    this.canGroupWithPrevious = false,
    this.showPreviousPerformance = false,
    super.key,
  });

  final DraftExercise exercise;
  final DraftEditorController controller;

  /// 1-based index shown in the leading chip. Null hides the chip.
  final int? position;

  /// 0-based index within the enclosing reorderable list. Non-null renders
  /// an explicit drag handle — preferred over a whole-card long-press,
  /// which is invisible to a screen reader and easy to trigger by accident
  /// while reaching for a set field.
  final int? dragHandleIndex;

  /// Letter ("A", "B", …) shown in the leading chip instead of [position]
  /// when this exercise is part of a superset.
  final String? supersetLabel;

  /// Whether this exercise is currently part of a superset.
  final bool isInSuperset;

  /// Whether "group with above" is available (there is an exercise above and
  /// this one isn't already grouped with it).
  final bool canGroupWithPrevious;

  /// Shows what this exercise's sets were last time, for someone trying to
  /// match or beat them, and the rest button. On for a live session only:
  /// when editing a past workout, the "last" session could be the one being
  /// edited.
  final bool showPreviousPerformance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);
    final String displayName = localizedExerciseName(
      context,
      ref.watch(exerciseSlugsByIdProvider),
      exercise.exerciseId,
      exercise.name,
    );

    final int completed =
        exercise.sets.where((DraftSet s) => s.isCompleted).length;
    // Working volume only. Must use the same rule as
    // `ActiveWorkoutNotifier.save`, which excludes warm-ups from the
    // persisted `totalVolumeKg` — otherwise this figure and the saved
    // workout's disagree for anyone who logs warm-up sets.
    final double volumeKg = exercise.sets
        .where(
            (DraftSet s) => s.isCompleted && !s.isWarmup && !exercise.isWarmup)
        .fold<double>(
            0, (double t, DraftSet s) => t + setVolumeKg(s.weightKg, s.reps));

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                if (position != null || supersetLabel != null) ...<Widget>[
                  _PositionChip(label: supersetLabel ?? '$position'),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  // Mid-session is exactly when someone wants a form
                  // reminder, so the heading opens the how-to sheet. A
                  // modal sheet over the session leaves the draft and any
                  // running rest timer untouched.
                  child: ExerciseInfoTapTarget(
                    exerciseId: exercise.exerciseId,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                displayName,
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            ExerciseInfoIcon(exerciseName: displayName),
                          ],
                        ),
                        if (isInSuperset) ...<Widget>[
                          const SizedBox(height: AppSpacing.xxs),
                          _SupersetTag(label: context.l10n.draftSuperset),
                        ],
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _summary(
                            context.l10n,
                            completed,
                            exercise.sets.length,
                            volumeKg,
                            unit,
                          ),
                          style: AppTypography.caption(theme),
                        ),
                        if (exercise.targetReps case final String target)
                          Text(
                            _target(context.l10n, target),
                            style: AppTypography.caption(theme),
                          ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<_DraftCardAction>(
                  onOpened: dropFocus,
                  tooltip: context.l10n.draftExerciseOptions(displayName),
                  icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                  onSelected: (_DraftCardAction action) => switch (action) {
                    _DraftCardAction.groupWithAbove =>
                      controller.groupWithPrevious(exercise.id),
                    _DraftCardAction.ungroup =>
                      controller.ungroupFromSuperset(exercise.id),
                    _DraftCardAction.remove =>
                      _removeWithUndo(context, displayName),
                  },
                  itemBuilder: (_) => <PopupMenuEntry<_DraftCardAction>>[
                    PopupMenuItem<_DraftCardAction>(
                      value: _DraftCardAction.groupWithAbove,
                      enabled: canGroupWithPrevious,
                      child: ListTile(
                        leading: const Icon(Icons.vertical_align_top),
                        title: Text(context.l10n.draftGroupWithAbove),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem<_DraftCardAction>(
                      value: _DraftCardAction.ungroup,
                      enabled: isInSuperset,
                      child: ListTile(
                        leading: const Icon(Icons.vertical_align_center),
                        title: Text(context.l10n.draftUngroup),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    // Behind the menu, separated and in the error colour,
                    // rather than a one-tap ✕ beside it; and it can be
                    // undone, since it takes every set with it.
                    const PopupMenuDivider(),
                    PopupMenuItem<_DraftCardAction>(
                      value: _DraftCardAction.remove,
                      child: ListTile(
                        leading:
                            Icon(Icons.delete_outline, color: scheme.error),
                        title: Text(
                          context.l10n.draftRemoveExercise(displayName),
                          style: TextStyle(color: scheme.error),
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
                if (dragHandleIndex != null)
                  ReorderableDragStartListener(
                    index: dragHandleIndex!,
                    child: Tooltip(
                      message: context.l10n.draftReorderExercise(displayName),
                      child: Icon(
                        Icons.drag_indicator,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
            if (showPreviousPerformance)
              _PreviousPerformanceLine(exerciseId: exercise.exerciseId),
            if (exercise.sets.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _SetTableHeader(unit: unit, isTimeBased: exercise.isTimeBased),
              const SizedBox(height: AppSpacing.xs),
              for (int i = 0; i < exercise.sets.length; i++)
                DraftSetRow(
                  key: ValueKey<String>(exercise.sets[i].id),
                  exerciseId: exercise.id,
                  set: exercise.sets[i],
                  index: i + 1,
                  controller: controller,
                  isTimeBased: exercise.isTimeBased,
                ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => controller.addSet(exercise.id),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(context.l10n.draftAddSet),
                  ),
                ),
                // Rest belongs to a workout under way, not to one being
                // corrected afterwards.
                if (showPreviousPerformance) ...<Widget>[
                  Container(
                    width: 1,
                    height: AppSpacing.xl,
                    color: scheme.outlineVariant,
                  ),
                  const Expanded(child: _RestButton()),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Removes the exercise and offers it back for [AppDuration.undoWindow].
  ///
  /// When editing a saved workout the removal is written within a second,
  /// so a slip there used to cost the sets for good.
  void _removeWithUndo(BuildContext context, String displayName) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final int index = dragHandleIndex ?? (position ?? 1) - 1;
    controller.removeExercise(exercise.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.draftExerciseRemoved(displayName)),
          duration: AppDuration.undoWindow,
          // See ActiveWorkoutPage: an action would keep it up for good.
          persist: false,
          action: SnackBarAction(
            label: context.l10n.actionUndo,
            onPressed: () => controller.restoreExercise(exercise, index),
          ),
        ),
      );
  }

  /// The program's rep target, held left to right in Arabic ("8-12").
  String _target(AppLocalizations l10n, String target) =>
      UnitFormatters.ltrRanges(
        exercise.isTimeBased
            ? l10n.draftTargetTimed(target)
            : l10n.draftTargetReps(target),
        l10n,
      );

  String _summary(
    AppLocalizations l10n,
    int completed,
    int total,
    double volumeKg,
    WeightUnit unit,
  ) {
    if (total == 0) {
      return l10n.draftNoSetsYet;
    }
    final String sets = l10n.draftSetsProgress(completed, total);
    // No "0 kg": bodyweight and timed sets have no volume to show.
    return volumeKg <= 0
        ? sets
        : '$sets · ${UnitFormatters.volume(volumeKg, unit, l10n)}';
  }
}

/// The exercise's ordinal (or superset letter) within the workout.
class _PositionChip extends StatelessWidget {
  const _PositionChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return ExcludeSemantics(
      child: Container(
        width: AppSpacing.xl,
        height: AppSpacing.xl,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        // The chip does not grow with the text size, so the label must not.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// A small uppercase pill marking a superset member.
class _SupersetTag extends StatelessWidget {
  const _SupersetTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// Actions on the overflow menu of an exercise card.
enum _DraftCardAction { groupWithAbove, ungroup, remove }

/// "Last time (12 Sep): 80 kg × 8 · 85 kg × 7" under an exercise's header.
///
/// One line rather than a "previous" column per set: a phone's set row has
/// no room for another column without squeezing the fields being typed
/// into. Renders nothing while loading, on error, or with no history — it
/// is a hint, and must never stand between someone and logging a set.
class _PreviousPerformanceLine extends ConsumerWidget {
  const _PreviousPerformanceLine({required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final PreviousPerformance? previous =
        ref.watch(previousPerformanceProvider(exerciseId)).value;
    if (previous == null || previous.sets.isEmpty) {
      return const SizedBox.shrink();
    }
    final ThemeData theme = Theme.of(context);
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);
    // Same set format as the workout detail screen, with non-breaking
    // spaces inside each set so a narrow phone wraps between sets, never
    // through one ("90 kg ×" / "6").
    final String sets = previous.sets
        .map(
          (PreviousSet s) => UnitFormatters.setWork(
            kg: s.weightKg,
            reps: s.reps,
            durationSeconds: s.durationSeconds,
            unit: unit,
            l10n: context.l10n,
          ),
        )
        .join(' · ');

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.history,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              context.l10n.draftLastTime(
                DateFormatters.of(context).axisLabel(previous.date),
                sets,
              ),
              style: AppTypography.caption(theme),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Names the set-row columns once, so each row can drop its field labels.
class _SetTableHeader extends StatelessWidget {
  const _SetTableHeader({required this.unit, required this.isTimeBased});

  final WeightUnit unit;
  final bool isTimeBased;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    // One line, shrunk to fit rather than wrapped: the set column is sized
    // for digits, and Arabic's "المجموعة" (or any label at a large system
    // font) would otherwise break mid-word onto a second line.
    Widget label(String text, {TextAlign align = TextAlign.start}) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: align == TextAlign.center
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          child: Text(
            text,
            textAlign: align,
            maxLines: 1,
            softWrap: false,
            style: AppTypography.eyebrow(theme),
          ),
        );

    return ExcludeSemantics(
      child: Row(
        children: <Widget>[
          SizedBox(
            width: _setNumberWidth,
            child: label(context.l10n.draftColumnSet),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: label(unit.label.toUpperCase())),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: label(
              isTimeBased
                  ? context.l10n.draftColumnDuration
                  : context.l10n.draftColumnReps,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: AppSpacing.minTapTarget,
            child: label(
              context.l10n.draftColumnDone,
              align: TextAlign.center,
            ),
          ),
          const SizedBox(width: _rowMenuWidth),
        ],
      ),
    );
  }
}

/// Column widths shared by the header and the rows so they stay aligned.
const double _setNumberWidth = AppSpacing.xxl;
const double _rowMenuWidth = AppSpacing.minTapTarget;

/// Starts the workout's rest countdown, which `RestTimerBar` then shows.
/// Names the length it will run for: the last one chosen there.
class _RestButton extends ConsumerWidget {
  const _RestButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched so the length follows a change made in the bar.
    ref.watch(restCountdownControllerProvider);
    final RestCountdownController rest =
        ref.read(restCountdownControllerProvider.notifier);
    final String length =
        UnitFormatters.duration(Duration(seconds: rest.restSeconds));
    return TextButton.icon(
      onPressed: rest.start,
      icon: const Icon(Icons.timer_outlined, size: 18),
      label: Text('${context.l10n.draftRest} · $length'),
    );
  }
}

/// Pushes up whatever a [DraftSetRow] is still holding back for its input
/// debounce. Call before reading the draft to save it.
///
/// Rows flush when focus leaves them, so this takes focus off the field
/// being typed in and waits for that to take effect. Focus changes are
/// applied in a microtask; a zero-length timer runs only after every pending
/// microtask, so by the time this returns the rows have flushed. Without it,
/// a value typed less than [AppDuration.inputDebounce] before "Finish" was
/// saved as whatever the field held before.
Future<void> commitPendingSetEdits() async {
  dropFocus();
  await Future<void>.delayed(Duration.zero);
}

/// A single set row. Owns and disposes its own controllers (ADR-5) and
/// pushes changes up to whichever [DraftEditorController] it was given.
///
/// Weights are entered in the user's display unit and converted to
/// kilograms here — ADR-1's boundary. A pound value never reaches the
/// controller.
class DraftSetRow extends ConsumerStatefulWidget {
  const DraftSetRow({
    required this.exerciseId,
    required this.set,
    required this.index,
    required this.controller,
    this.isTimeBased = false,
    super.key,
  });

  final String exerciseId;
  final DraftSet set;

  /// 1-based position within the exercise, shown in the leading column and
  /// used in the row's semantic labels.
  final int index;
  final DraftEditorController controller;

  /// Whether this row logs a held duration instead of reps.
  final bool isTimeBased;

  @override
  ConsumerState<DraftSetRow> createState() => _DraftSetRowState();
}

/// The text fields of a [DraftSetRow], each with its own input debounce.
enum _SetField { weight, reps, duration }

class _DraftSetRowState extends ConsumerState<DraftSetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _durationController;

  /// Focus of the reps field, or the seconds one for a timed exercise.
  final FocusNode _workFocus = FocusNode();

  /// The unit the text field currently holds a value in. When the user
  /// switches kg/lb mid-workout the displayed number has to be rewritten,
  /// otherwise a 100 entered as kg would silently be re-read as 100 lb.
  WeightUnit? _renderedUnit;

  /// Each field's running input debounce, and the push it will make when it
  /// fires. Kept apart so [_flushPending] can make the push early.
  final Map<_SetField, Timer> _debounces = <_SetField, Timer>{};
  final Map<_SetField, VoidCallback> _pendingPushes =
      <_SetField, VoidCallback>{};

  /// Pushes [push] once [field] has been still for
  /// [AppDuration.inputDebounce], replacing any push already waiting.
  void _debounce(_SetField field, VoidCallback push) {
    _debounces.remove(field)?.cancel();
    _pendingPushes[field] = push;
    _debounces[field] = Timer(AppDuration.inputDebounce, () {
      _debounces.remove(field);
      _pendingPushes.remove(field)?.call();
    });
  }

  /// Drops [field]'s waiting push: its text no longer holds a usable value.
  void _cancelDebounce(_SetField field) {
    _debounces.remove(field)?.cancel();
    _pendingPushes.remove(field);
  }

  /// Makes every waiting push now. Runs when focus leaves the row, which is
  /// what [commitPendingSetEdits] relies on before a save.
  void _flushPending() {
    for (final Timer timer in _debounces.values) {
      timer.cancel();
    }
    _debounces.clear();
    final List<VoidCallback> pushes = _pendingPushes.values.toList();
    _pendingPushes.clear();
    for (final VoidCallback push in pushes) {
      push();
    }
  }

  /// What a field holds, read from its text rather than from [DraftSet],
  /// which is one rebuild behind an edit just pushed. [stored] stands in for
  /// text that is not a number.
  static int _read(TextEditingController controller, int stored) =>
      controller.text.trim().isEmpty
          ? 0
          : parseIntegerInput(controller.text) ?? stored;

  /// Whether the row holds reps or held time. A timed exercise logged
  /// before it was one can hold reps, and the other way round.
  bool get _hasWork =>
      (widget.isTimeBased
              ? widget.set.reps
              : _read(_repsController, widget.set.reps)) >
          0 ||
      (widget.isTimeBased
              ? _read(_durationController, widget.set.durationSeconds ?? 0)
              : widget.set.durationSeconds ?? 0) >
          0;

  /// When the row loses focus: pushes what is waiting, puts the stored
  /// value back over text that is not a number ("8.5.5"), so the field
  /// never shows something other than what will be saved, and unticks a set
  /// whose reps were cleared.
  void _onLeft() {
    _flushPending();
    if (!mounted) return;
    if (_weightController.text.isNotEmpty &&
        parseDecimalInput(_weightController.text) == null) {
      _weightController.text = _weightText(widget.set.weightKg, _renderedUnit);
    }
    if (widget.set.isCompleted && !_hasWork) {
      widget.controller.updateSet(
        widget.exerciseId,
        widget.set.id,
        isCompleted: false,
      );
    }
  }

  /// Ticks or unticks the set. An empty one is not ticked: it was counted
  /// as a completed set of 0 reps. The reps (or seconds) are asked for
  /// instead, with the cursor put there.
  void _setDone(bool value) {
    _flushPending();
    if (value && !_hasWork) {
      _workFocus.requestFocus();
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              widget.isTimeBased
                  ? context.l10n.draftEnterSecondsFirst
                  : context.l10n.draftEnterRepsFirst,
            ),
          ),
        );
      return;
    }
    // Logging a set is the most frequent action in the app; give it
    // the tick HapticsService.impact() exists for. Same switch as
    // the timer's cues, so "Haptics off" means off everywhere.
    if (value && ref.read(timerSettingsControllerProvider).hapticsEnabled) {
      unawaited(ref.read(hapticsServiceProvider).impact());
    }
    widget.controller.updateSet(
      widget.exerciseId,
      widget.set.id,
      isCompleted: value,
    );
  }

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController();
    _repsController = TextEditingController(text: _repsText(widget.set.reps));
    _durationController =
        TextEditingController(text: _durationText(widget.set.durationSeconds));
  }

  @override
  void didUpdateWidget(covariant DraftSetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.set.id != widget.set.id) return;
    _sync(_weightController, _weightText(widget.set.weightKg, _renderedUnit));
    _sync(_repsController, _repsText(widget.set.reps));
    _sync(_durationController, _durationText(widget.set.durationSeconds));
  }

  @override
  void dispose() {
    for (final Timer timer in _debounces.values) {
      timer.cancel();
    }
    _weightController.dispose();
    _repsController.dispose();
    _durationController.dispose();
    _workFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);

    if (_renderedUnit != unit) {
      _renderedUnit = unit;
      _weightController.text = _weightText(widget.set.weightKg, unit);
    }

    final bool done = widget.set.isCompleted;
    final int index = widget.index;

    // Leaving the row (another row, a menu, the Finish button's unfocus)
    // pushes any edit still inside its debounce. Never takes focus itself.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (bool hasFocus) {
        if (!hasFocus) _onLeft();
      },
      // A logged set reads as done at a glance, not only by its checkbox.
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
        child: AnimatedContainer(
          duration: AppDuration.fast,
          decoration: BoxDecoration(
            color: done
                ? scheme.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: _setNumberWidth,
                // "W" in place of the number for a warm-up, as lifting logs
                // write it. Shrunk to fit: the Arabic word is longer.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.set.isWarmup
                        ? context.l10n.draftWarmupMark
                        : '$index',
                    semanticsLabel: widget.set.isWarmup
                        ? context.l10n.draftWarmupSemantic(index)
                        : null,
                    style: AppTypography.numeric(
                      theme.textTheme.titleSmall ?? const TextStyle(),
                    ).copyWith(
                      color: done ? scheme.primary : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _NumberField(
                  controller: _weightController,
                  semanticLabel:
                      context.l10n.draftSetWeightSemantic(index, unit.label),
                  decimal: true,
                  max: UnitFormatters.fromKg(_maxWeightKg, unit),
                  onChanged: (String value) {
                    // An emptied field is no weight. It kept the old one,
                    // unseen, and saved it.
                    final double? entered =
                        value.isEmpty ? 0 : parseDecimalInput(value);
                    if (entered == null || !entered.isFinite || entered < 0) {
                      _cancelDebounce(_SetField.weight);
                      return;
                    }
                    final double kg = UnitFormatters.toKg(entered, unit);
                    if (kg > _maxWeightKg) {
                      _cancelDebounce(_SetField.weight);
                      return;
                    }
                    _debounce(_SetField.weight, () {
                      if (!mounted) return;
                      widget.controller.updateSet(
                        widget.exerciseId,
                        widget.set.id,
                        weightKg: kg,
                      );
                    });
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: widget.isTimeBased
                    ? _NumberField(
                        controller: _durationController,
                        focusNode: _workFocus,
                        max: _maxDurationSeconds,
                        semanticLabel:
                            context.l10n.draftSetDurationSemantic(index),
                        onChanged: (String value) {
                          final int? seconds =
                              value.isEmpty ? 0 : parseIntegerInput(value);
                          if (seconds == null ||
                              seconds < 0 ||
                              seconds > _maxDurationSeconds) {
                            _cancelDebounce(_SetField.duration);
                            return;
                          }
                          _debounce(_SetField.duration, () {
                            if (!mounted) return;
                            widget.controller.updateSet(
                              widget.exerciseId,
                              widget.set.id,
                              durationSeconds: seconds,
                            );
                          });
                        },
                      )
                    : _NumberField(
                        controller: _repsController,
                        focusNode: _workFocus,
                        max: _maxReps,
                        semanticLabel: context.l10n.draftSetRepsSemantic(index),
                        onChanged: (String value) {
                          final int? reps =
                              value.isEmpty ? 0 : parseIntegerInput(value);
                          if (reps == null || reps < 0 || reps > _maxReps) {
                            _cancelDebounce(_SetField.reps);
                            return;
                          }
                          _debounce(_SetField.reps, () {
                            if (!mounted) return;
                            widget.controller.updateSet(
                              widget.exerciseId,
                              widget.set.id,
                              reps: reps,
                            );
                          });
                        },
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SetDoneButton(
                done: done,
                index: index,
                onChanged: _setDone,
              ),
              SizedBox(
                width: _rowMenuWidth,
                child: PopupMenuButton<_SetAction>(
                  onOpened: dropFocus,
                  tooltip: context.l10n.draftSetOptionsSemantic(index),
                  icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                  padding: EdgeInsets.zero,
                  onSelected: (_SetAction action) => switch (action) {
                    _SetAction.warmup => widget.controller.updateSet(
                        widget.exerciseId,
                        widget.set.id,
                        isWarmup: !widget.set.isWarmup,
                      ),
                    _SetAction.details => _showSetDetails(),
                    _SetAction.duplicate => widget.controller
                        .duplicateSet(widget.exerciseId, widget.set.id),
                    _SetAction.remove => widget.controller
                        .removeSet(widget.exerciseId, widget.set.id),
                  },
                  itemBuilder: (_) => <PopupMenuEntry<_SetAction>>[
                    PopupMenuItem<_SetAction>(
                      value: _SetAction.warmup,
                      child: ListTile(
                        leading:
                            const Icon(Icons.local_fire_department_outlined),
                        title: Text(
                          widget.set.isWarmup
                              ? context.l10n.draftUnmarkWarmup
                              : context.l10n.draftMarkWarmup,
                        ),
                        subtitle: widget.set.isWarmup
                            ? null
                            : Text(context.l10n.draftWarmupHint),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem<_SetAction>(
                      value: _SetAction.details,
                      child: ListTile(
                        leading: const Icon(Icons.speed_outlined),
                        title: Text(context.l10n.draftRpeAndRest),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem<_SetAction>(
                      value: _SetAction.duplicate,
                      child: ListTile(
                        leading: const Icon(Icons.copy_outlined),
                        title: Text(context.l10n.draftDuplicateSet),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem<_SetAction>(
                      value: _SetAction.remove,
                      child: ListTile(
                        leading: const Icon(Icons.remove_circle_outline),
                        title: Text(context.l10n.draftRemoveSet),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSetDetails() async {
    final (int?, int?)? result = await showDialog<(int?, int?)>(
      context: context,
      builder: (_) => _SetDetailsDialog(
        index: widget.index,
        rpeTimes10: widget.set.rpeTimes10,
        restSeconds: widget.set.restSeconds,
      ),
    );
    if (!mounted || result == null) return;
    // Not `updateSet`: an emptied field has to clear the value, and there a
    // null means "unchanged".
    await widget.controller.replaceSetDetails(
      widget.exerciseId,
      widget.set.id,
      rpeTimes10: result.$1,
      restSeconds: result.$2,
    );
  }

  void _sync(TextEditingController controller, String value) {
    if (controller.text != value && !controller.selection.isValid) {
      controller.text = value;
    }
  }

  static String _repsText(int reps) => reps == 0 ? '' : '$reps';

  static String _durationText(int? seconds) =>
      seconds == null || seconds == 0 ? '' : '$seconds';

  static String _weightText(double kg, WeightUnit? unit) {
    if (kg == 0) return '';
    final double display = unit == null ? kg : UnitFormatters.fromKg(kg, unit);
    return UnitFormatters.plain(display);
  }
}

enum _SetAction { warmup, details, duplicate, remove }

/// The "RPE and rest time" dialog of a [DraftSetRow]. Pops with
/// `(rpeTimes10, restSeconds)`, or with nothing when cancelled. An empty
/// field pops as null, which clears that value on the set.
///
/// A widget of its own so that it owns its controllers (ADR-5) and disposes
/// them when it leaves the tree. They used to be created by the row and
/// disposed as soon as `showDialog` returned, which is while the dialog is
/// still animating out with both fields mounted. A rebuild in that window
/// threw "TextEditingController was used after being disposed", and tearing
/// the route down afterwards failed Flutter's `_dependents.isEmpty`
/// assertion, replacing the whole screen with the error view.
class _SetDetailsDialog extends StatefulWidget {
  const _SetDetailsDialog({
    required this.index,
    required this.rpeTimes10,
    required this.restSeconds,
  });

  /// 1-based position of the set, for the title.
  final int index;
  final int? rpeTimes10;
  final int? restSeconds;

  @override
  State<_SetDetailsDialog> createState() => _SetDetailsDialogState();
}

class _SetDetailsDialogState extends State<_SetDetailsDialog> {
  late final TextEditingController _rpeController = TextEditingController(
    text: widget.rpeTimes10 == null
        ? ''
        : (widget.rpeTimes10! / 10).toStringAsFixed(1),
  );
  late final TextEditingController _restController = TextEditingController(
    text: widget.restSeconds?.toString() ?? '',
  );

  @override
  void dispose() {
    _rpeController.dispose();
    _restController.dispose();
    super.dispose();
  }

  /// What the field said was wrong the last time Save was pressed. Cleared
  /// as soon as that field is edited.
  String? _rpeError;
  String? _restError;

  void _save() {
    final AppLocalizations l10n = context.l10n;
    final String rpeText = _rpeController.text.trim();
    final String restText = _restController.text.trim();
    // Empty is a valid answer ("no RPE"). Anything else has to be a number
    // in range: text that does not parse must not be read as empty, or a
    // typo would silently wipe the value.
    final double? rpe = rpeText.isEmpty ? null : parseDecimalInput(rpeText);
    final int? rest = restText.isEmpty ? null : parseIntegerInput(restText);
    final bool rpeInvalid = rpeText.isNotEmpty &&
        (rpe == null || !rpe.isFinite || rpe < _minRpe || rpe > _maxRpe);
    final bool restInvalid = restText.isNotEmpty &&
        (rest == null || rest < 0 || rest > _maxRestSeconds);
    if (rpeInvalid || restInvalid) {
      setState(() {
        _rpeError = rpeInvalid ? l10n.draftRpeInvalid : null;
        _restError = restInvalid ? l10n.draftRestInvalid : null;
      });
      return;
    }
    Navigator.pop(context, (rpe == null ? null : (rpe * 10).round(), rest));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.draftSetDetailsTitle(widget.index)),
      // With an error line under each field and the keyboard up, the
      // content can be taller than a small phone has room for.
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: _rpeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: <TextInputFormatter>[
              const NumberInputFormatter.decimal(),
            ],
            decoration: InputDecoration(
              labelText: UnitFormatters.ltrRanges(
                context.l10n.draftRpeField,
                context.l10n,
              ),
              errorText: _rpeError,
              errorMaxLines: 3,
            ),
            onChanged: (_) {
              if (_rpeError != null) setState(() => _rpeError = null);
            },
          ),
          TextField(
            controller: _restController,
            keyboardType: TextInputType.number,
            inputFormatters: <TextInputFormatter>[
              const NumberInputFormatter.integer(),
            ],
            decoration: InputDecoration(
              labelText: context.l10n.draftRestBeforeSetField,
              errorText: _restError,
              errorMaxLines: 3,
            ),
            onChanged: (_) {
              if (_restError != null) setState(() => _restError = null);
            },
          ),
        ],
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
}

/// Bare numeric field sized for a table cell.
///
/// Labels live in the column header, so the field itself carries only a
/// semantic label for screen readers.
class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.semanticLabel,
    required this.onChanged,
    required this.max,
    this.focusNode,
    this.decimal = false,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;

  /// The largest number the field takes; a digit that would pass it is not
  /// typed. It used to appear and then be left out of what was saved.
  final num max;
  final String semanticLabel;
  final ValueChanged<String> onChanged;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    // The visible label is the column header, so the field carries the
    // full description for screen readers instead. Semantics merges into
    // the field's own node rather than replacing it, which keeps the
    // editing actions intact.
    return Semantics(
      label: semanticLabel,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        textAlign: TextAlign.center,
        style: AppTypography.numeric(
          theme.textTheme.titleMedium ?? const TextStyle(),
        ),
        inputFormatters: <TextInputFormatter>[
          if (decimal)
            const NumberInputFormatter.decimal()
          else
            const NumberInputFormatter.integer(),
          TextInputFormatter.withFunction(
            (TextEditingValue old, TextEditingValue typed) =>
                (parseDecimalInput(typed.text) ?? 0) > max ? old : typed,
          ),
        ],
        decoration: const InputDecoration(
          hintText: '0',
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

/// Large, unmistakable "set complete" toggle.
///
/// The primary interaction on this screen, so it gets a full tap target and
/// signals state with a fill *and* an icon — never colour alone.
class _SetDoneButton extends StatelessWidget {
  const _SetDoneButton({
    required this.done,
    required this.index,
    required this.onChanged,
  });

  final bool done;
  final int index;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    // State is carried by the fill, not by hue alone: an unlogged set is a
    // hollow outlined square, a logged one is a solid primary square. The
    // hollow state used to be a grey fill with a grey tick, which read as
    // "already done" at arm's length.
    final BorderRadius radius = BorderRadius.circular(AppRadius.sm);
    return Semantics(
      label: context.l10n.draftSetCompleteSemantic(index),
      toggled: done,
      container: true,
      child: Material(
        color: done ? scheme.primary : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: done
              ? BorderSide.none
              : BorderSide(color: scheme.outline, width: 1.5),
        ),
        child: InkWell(
          onTap: () => onChanged(!done),
          borderRadius: radius,
          child: SizedBox(
            width: AppSpacing.minTapTarget,
            height: AppSpacing.minTapTarget,
            child: Icon(
              Icons.check,
              size: 20,
              color: done ? scheme.onPrimary : scheme.outline,
            ),
          ),
        ),
      ),
    );
  }
}
