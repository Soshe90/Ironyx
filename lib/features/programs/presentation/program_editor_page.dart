import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/database/tables/exercises.dart';
import '../../../core/database/tables/templates.dart' show kMaxTargetSets;
import '../../../core/error_reporting.dart';
import '../../../core/formatters/number_input.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/superset_grouping.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/drop_focus.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../library/domain/exercise_catalogue_l10n.dart';
import '../../library/presentation/exercise_picker_sheet.dart';
import '../domain/program_draft.dart';
import '../domain/program_editor_controller.dart';

enum _DayAction { moveUp, moveDown, remove }

enum _ExerciseAction { moveUp, moveDown, remove, groupWithAbove, ungroup }

/// Create/edit screen for a custom (non-built-in) program: name, days, and
/// each day's exercises with target sets/reps.
///
/// [programId] is null when creating a new program.
class ProgramEditorPage extends ConsumerWidget {
  const ProgramEditorPage({this.programId, super.key});

  final String? programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<ProgramDraft> draftAsync =
        ref.watch(programEditorControllerProvider(programId));
    final bool isEditing = programId != null;

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop) unawaited(_leave(context, ref));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            isEditing
                ? context.l10n.programEditTitle
                : context.l10n.programNewTitle,
          ),
          actions: <Widget>[
            if (isEditing)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: context.l10n.programDeleteTooltip,
                onPressed: () => _delete(context, ref),
              ),
            IconButton(
              icon: const Icon(Icons.check),
              tooltip: context.l10n.actionSave,
              onPressed:
                  draftAsync.value == null ? null : () => _save(context, ref),
            ),
          ],
        ),
        body: draftAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorView(
            title: context.l10n.programLoadFailed,
            details: error.toString(),
          ),
          data: (draft) => _EditorBody(programId: programId, draft: draft),
        ),
      ),
    );
  }

  /// Back, by the arrow or the system gesture. Edits that can be saved are;
  /// for the rest it asks, saying what is missing.
  ///
  /// A program with a day still empty is never auto-saved, so leaving one
  /// dropped every change made since, a new name included, without a word.
  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final ProgramEditorController notifier =
        ref.read(programEditorControllerProvider(programId).notifier);
    final AppLocalizations l10n = context.l10n;
    if (notifier.hasUnsavedChanges) {
      String? reason;
      try {
        final ProgramSaveProblem? problem = await notifier.problem();
        if (problem == null) {
          await notifier.save();
        } else {
          reason = _explain(problem, l10n);
        }
      } on Object catch (error, stackTrace) {
        reportError(error, stackTrace, context: 'ProgramEditorPage.leave');
        reason = l10n.programSaveFailed;
      }
      if (!context.mounted) return;
      if (reason != null) {
        final bool? leave = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: Text(l10n.programLeaveTitle),
            content: Text(l10n.programLeaveBody(reason!)),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.programLeave),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.programKeepEditing),
              ),
            ],
          ),
        );
        if (leave != true || !context.mounted) return;
      }
    }
    context.pop();
  }

  static String _explain(ProgramSaveProblem problem, AppLocalizations l10n) =>
      switch (problem) {
        ProgramSaveProblem.noName => l10n.programGiveName,
        ProgramSaveProblem.noDays => l10n.programAddDayValidation,
        ProgramSaveProblem.emptyDay => l10n.programDayNeedsExercise,
        ProgramSaveProblem.nameTaken => l10n.programNameTaken,
      };

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final notifier =
        ref.read(programEditorControllerProvider(programId).notifier);
    final ProgramSaveProblem? problem;
    try {
      problem = await notifier.problem();
      if (problem == null) await notifier.save();
    } on Object catch (error, stackTrace) {
      // It escaped the tap: Save did nothing and said nothing.
      reportError(error, stackTrace, context: 'ProgramEditorPage.save');
      if (context.mounted) {
        _showMessage(context, context.l10n.programSaveFailed);
      }
      return;
    }
    if (!context.mounted) return;
    if (problem != null) {
      _showMessage(context, _explain(problem, context.l10n));
      return;
    }
    // Refreshing `programDetailProvider` is the detail page's job, done
    // once its `pushNamed` future resolves (see `_EditProgramAction`) —
    // not here. Invalidating it from this side races the pop transition:
    // the page beneath would flip loading -> data while mid-animation,
    // which is a reproducible layout/semantics crash, not just a glitch.
    context.pop();
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.programDeleteTitle),
        content: Text(context.l10n.programDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(programEditorControllerProvider(programId).notifier)
          .delete();
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace, context: 'ProgramEditorPage.delete');
      if (context.mounted) {
        _showMessage(context, context.l10n.programSaveFailed);
      }
      return;
    }
    if (!context.mounted) return;
    // Pop both the editor and the (now-deleted) detail page beneath it.
    context.pop();
    if (context.canPop()) context.pop();
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _EditorBody extends ConsumerStatefulWidget {
  const _EditorBody({required this.programId, required this.draft});

  final String? programId;
  final ProgramDraft draft;

  @override
  ConsumerState<_EditorBody> createState() => _EditorBodyState();
}

class _EditorBodyState extends ConsumerState<_EditorBody> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.draft.name);
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.draft.description ?? '');

  ProgramEditorController get _notifier => ref.read(
        programEditorControllerProvider(widget.programId).notifier,
      );

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ProgramDraft draft = widget.draft;

    return PageBody(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: <Widget>[
          SectionHeader(title: context.l10n.programDetails),
          // Program details sit directly on the page rather than inside a card.
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: context.l10n.programNameField,
            ),
            onChanged: _notifier.setName,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _descriptionController,
            decoration: InputDecoration(
              labelText: context.l10n.programDescriptionField,
            ),
            onChanged: (value) =>
                _notifier.setDescription(value.isEmpty ? null : value),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: context.l10n.programDays,
            subtitle: draft.days.isEmpty
                ? context.l10n.programDaysRequired
                : context.l10n.dayCount(draft.days.length),
          ),
          for (var i = 0; i < draft.days.length; i++)
            Padding(
              key: ValueKey<String>(draft.days[i].id),
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _DayEditorCard(
                programId: widget.programId,
                day: draft.days[i],
                position: i + 1,
                canMoveUp: i > 0,
                canMoveDown: i < draft.days.length - 1,
              ),
            ),
          OutlinedButton.icon(
            onPressed: _notifier.addDay,
            icon: const Icon(Icons.add),
            label: Text(context.l10n.programAddDay),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _DayEditorCard extends ConsumerStatefulWidget {
  const _DayEditorCard({
    required this.programId,
    required this.day,
    required this.position,
    required this.canMoveUp,
    required this.canMoveDown,
  });

  final String? programId;
  final ProgramDraftDay day;

  /// 1-based ordinal shown in the card header.
  final int position;
  final bool canMoveUp;
  final bool canMoveDown;

  @override
  ConsumerState<_DayEditorCard> createState() => _DayEditorCardState();
}

class _DayEditorCardState extends ConsumerState<_DayEditorCard> {
  late final TextEditingController _dayNameController =
      TextEditingController(text: widget.day.dayName);

  @override
  void didUpdateWidget(covariant _DayEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.day.id != widget.day.id) return;
    _sync(_dayNameController, widget.day.dayName);
  }

  @override
  void dispose() {
    _dayNameController.dispose();
    super.dispose();
  }

  ProgramEditorController get _notifier => ref.read(
        programEditorControllerProvider(widget.programId).notifier,
      );

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final List<String?> labels = supersetLabels(
      [for (final exercise in widget.day.exercises) exercise.supersetGroupId],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Reorder and delete collapse into one menu: three icon buttons
          // alongside the name field left it barely wider than the label.
          Row(
            children: <Widget>[
              Text(
                context.l10n.programDayLabel(widget.position),
                style: AppTypography.eyebrow(Theme.of(context)),
              ),
              const Spacer(),
              PopupMenuButton<_DayAction>(
                onOpened: dropFocus,
                tooltip: context.l10n.programDayOptions(widget.position),
                icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                onSelected: (_DayAction action) => switch (action) {
                  _DayAction.moveUp => _notifier.moveDay(widget.day.id, -1),
                  _DayAction.moveDown => _notifier.moveDay(widget.day.id, 1),
                  _DayAction.remove => _notifier.removeDay(widget.day.id),
                },
                itemBuilder: (_) => <PopupMenuEntry<_DayAction>>[
                  PopupMenuItem<_DayAction>(
                    value: _DayAction.moveUp,
                    enabled: widget.canMoveUp,
                    child: ListTile(
                      leading: const Icon(Icons.arrow_upward),
                      title: Text(context.l10n.programMoveUp),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_DayAction>(
                    value: _DayAction.moveDown,
                    enabled: widget.canMoveDown,
                    child: ListTile(
                      leading: const Icon(Icons.arrow_downward),
                      title: Text(context.l10n.programMoveDown),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_DayAction>(
                    value: _DayAction.remove,
                    child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: Text(context.l10n.programRemoveDay),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          TextField(
            controller: _dayNameController,
            decoration: InputDecoration(
              labelText: context.l10n.programDayNameField,
            ),
            onChanged: (value) => _notifier.renameDay(widget.day.id, value),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < widget.day.exercises.length; i++)
            _ExerciseEditorRow(
              key: ValueKey(widget.day.exercises[i].id),
              programId: widget.programId,
              dayId: widget.day.id,
              exercise: widget.day.exercises[i],
              canMoveUp: i > 0,
              canMoveDown: i < widget.day.exercises.length - 1,
              supersetLabel: labels[i],
              isInSuperset: labels[i] != null,
              canGroupWithPrevious: i > 0 &&
                  !(widget.day.exercises[i].supersetGroupId != null &&
                      widget.day.exercises[i].supersetGroupId ==
                          widget.day.exercises[i - 1].supersetGroupId),
            ),
          const SizedBox(height: AppSpacing.xs),
          TextButton.icon(
            onPressed: () => _addExercise(context),
            icon: const Icon(Icons.add),
            label: Text(context.l10n.programAddExercise),
          ),
          if (widget.day.exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                context.l10n.programNoExercises,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addExercise(BuildContext context) async {
    dropFocus();
    final Exercise? exercise = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const ExercisePickerSheet(),
    );
    if (exercise == null) return;
    _notifier.addExercise(
      widget.day.id,
      exerciseId: exercise.id,
      name: exercise.name,
    );
  }

  void _sync(TextEditingController controller, String value) {
    if (controller.text != value && !controller.selection.isValid) {
      controller.text = value;
    }
  }
}

class _ExerciseEditorRow extends ConsumerStatefulWidget {
  const _ExerciseEditorRow({
    required this.programId,
    required this.dayId,
    required this.exercise,
    required this.canMoveUp,
    required this.canMoveDown,
    this.supersetLabel,
    this.isInSuperset = false,
    this.canGroupWithPrevious = false,
    super.key,
  });

  final String? programId;
  final String dayId;
  final ProgramDraftExercise exercise;
  final bool canMoveUp;
  final bool canMoveDown;

  /// Letter ("A", "B", …) shown next to the name for a superset member.
  final String? supersetLabel;

  /// Whether this exercise is currently part of a superset.
  final bool isInSuperset;

  /// Whether "group with above" is available.
  final bool canGroupWithPrevious;

  @override
  ConsumerState<_ExerciseEditorRow> createState() => _ExerciseEditorRowState();
}

class _ExerciseEditorRowState extends ConsumerState<_ExerciseEditorRow> {
  late final TextEditingController _setsController =
      TextEditingController(text: '${widget.exercise.targetSets}');
  late final TextEditingController _repsController =
      TextEditingController(text: widget.exercise.targetReps ?? '');

  @override
  void didUpdateWidget(covariant _ExerciseEditorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) return;
    _sync(_setsController, '${widget.exercise.targetSets}');
    _sync(_repsController, widget.exercise.targetReps ?? '');
  }

  @override
  void dispose() {
    _setsController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  ProgramEditorController get _notifier => ref.read(
        programEditorControllerProvider(widget.programId).notifier,
      );

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    // `ProgramDraftExercise` only carries the DB's raw English name (no
    // slug of its own, unlike `ProgramDayExercise` on the read-only detail
    // page — see the "translate exercise names inside program day cards"
    // fix), so translation here goes through the id-keyed lookup instead.
    final Map<String, String> slugsById = ref.watch(exerciseSlugsByIdProvider);
    final String displayName = localizedExerciseName(
      context,
      slugsById,
      widget.exercise.exerciseId,
      widget.exercise.name,
    );

    // Name and controls on one line, the two target fields on the next.
    // Fitting all five across a phone left the fields ~56dp wide, which is
    // not enough for a label and a two-digit value.
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    if (widget.isInSuperset) ...<Widget>[
                      Container(
                        width: AppSpacing.xl,
                        height: AppSpacing.xl,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            widget.supersetLabel!,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: Text(
                        displayName,
                        style: theme.textTheme.bodyLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_ExerciseAction>(
                onOpened: dropFocus,
                tooltip: context.l10n.programExerciseOptions(displayName),
                icon: Icon(Icons.more_vert, color: scheme.onSurfaceVariant),
                onSelected: (_ExerciseAction action) => switch (action) {
                  _ExerciseAction.moveUp => _notifier.moveExercise(
                      widget.dayId, widget.exercise.id, -1),
                  _ExerciseAction.moveDown =>
                    _notifier.moveExercise(widget.dayId, widget.exercise.id, 1),
                  _ExerciseAction.groupWithAbove => _notifier.groupWithPrevious(
                      widget.dayId, widget.exercise.id),
                  _ExerciseAction.ungroup => _notifier.ungroupFromSuperset(
                      widget.dayId, widget.exercise.id),
                  _ExerciseAction.remove =>
                    _notifier.removeExercise(widget.dayId, widget.exercise.id),
                },
                itemBuilder: (_) => <PopupMenuEntry<_ExerciseAction>>[
                  PopupMenuItem<_ExerciseAction>(
                    value: _ExerciseAction.moveUp,
                    enabled: widget.canMoveUp,
                    child: ListTile(
                      leading: const Icon(Icons.arrow_upward),
                      title: Text(context.l10n.programMoveUp),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_ExerciseAction>(
                    value: _ExerciseAction.moveDown,
                    enabled: widget.canMoveDown,
                    child: ListTile(
                      leading: const Icon(Icons.arrow_downward),
                      title: Text(context.l10n.programMoveDown),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_ExerciseAction>(
                    value: _ExerciseAction.groupWithAbove,
                    enabled: widget.canGroupWithPrevious,
                    child: ListTile(
                      leading: const Icon(Icons.vertical_align_top),
                      title: Text(context.l10n.programGroupWithAbove),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_ExerciseAction>(
                    value: _ExerciseAction.ungroup,
                    enabled: widget.isInSuperset,
                    child: ListTile(
                      leading: const Icon(Icons.vertical_align_center),
                      title: Text(context.l10n.programUngroup),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<_ExerciseAction>(
                    value: _ExerciseAction.remove,
                    child: ListTile(
                      leading: const Icon(Icons.close),
                      title: Text(context.l10n.programRemoveExercise),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _setsController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const <TextInputFormatter>[
                    NumberInputFormatter.integer(),
                  ],
                  style: AppTypography.numeric(
                    theme.textTheme.bodyLarge ?? const TextStyle(),
                  ),
                  decoration: InputDecoration(
                    labelText: context.l10n.programSetsField,
                  ),
                  onChanged: (value) {
                    final sets = parseIntegerInput(value);
                    if (sets != null && sets > 0 && sets <= kMaxTargetSets) {
                      _notifier.setExerciseTargetSets(
                        widget.dayId,
                        widget.exercise.id,
                        sets,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _repsController,
                  style: AppTypography.numeric(
                    theme.textTheme.bodyLarge ?? const TextStyle(),
                  ),
                  decoration: InputDecoration(
                    labelText: context.l10n.programRepsField,
                  ),
                  onChanged: (value) => _notifier.setExerciseTargetReps(
                    widget.dayId,
                    widget.exercise.id,
                    value.isEmpty ? null : value,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _sync(TextEditingController controller, String value) {
    if (controller.text != value && !controller.selection.isValid) {
      controller.text = value;
    }
  }
}
