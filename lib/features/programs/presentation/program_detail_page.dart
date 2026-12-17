import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/daos/program_dao.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/router/routes.dart';
import '../../../core/superset_grouping.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/stat_strip.dart';
import '../../library/presentation/widgets/exercise_detail_sheet.dart';
import '../../tracker/domain/active_workout_notifier.dart';
import '../../tracker/domain/workout_draft.dart';
import '../domain/program_catalogue_l10n.dart';
import '../domain/program_providers.dart';

/// Read-only view of a program: its ordered day-templates (Workout A/B/C…),
/// each with its exercises and a start action.
class ProgramDetailPage extends ConsumerWidget {
  const ProgramDetailPage({required this.programId, super.key});

  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(programDetailProvider(programId));
    // Built-in programs are editable too — the first edit converts them to
    // custom (see `ProgramDao.updateProgramWithDays`), so the seed data is
    // a starting point rather than a read-only fixture.
    final bool showEditAction = detailAsync.value != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.programTitle),
        actions: <Widget>[
          // Always mounted (never conditionally inserted/removed), even
          // though visibility depends on async data — a widget that
          // appears/disappears from the tree as a provider cycles
          // loading -> data has been a real crash trigger elsewhere in
          // this app (see the Dashboard's hero card), so this avoids that
          // class of bug here defensively even though it isn't confirmed
          // to be reachable for this specific action.
          Visibility(
            visible: showEditAction,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            maintainSemantics: true,
            child: _EditProgramAction(programId: programId),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          title: context.l10n.programLoadFailed,
          details: error.toString(),
          onRetry: () => ref.invalidate(programDetailProvider(programId)),
        ),
        data: (detail) {
          if (detail == null) {
            return EmptyState(
              icon: Icons.event_busy,
              title: context.l10n.programNotFound,
              message: context.l10n.programNotFoundMessage,
            );
          }
          return _ProgramDetailBody(detail: detail);
        },
      ),
    );
  }
}

class _EditProgramAction extends ConsumerWidget {
  const _EditProgramAction({required this.programId});

  final String programId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      icon: const Icon(Icons.edit_outlined),
      tooltip: context.l10n.programEditTooltip,
      onPressed: () async {
        await context.pushNamed(
          Routes.programEditName,
          pathParameters: {'id': programId},
        );
        // Refreshed here, once the editor is actually done, rather than
        // the editor invalidating this page's provider directly — this
        // page shouldn't be a dependency the editor has to know about.
        if (context.mounted) ref.invalidate(programDetailProvider(programId));
      },
    );
  }
}

class _ProgramDetailBody extends ConsumerWidget {
  const _ProgramDetailBody({required this.detail});

  final ProgramDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final program = detail.program;
    final ThemeData theme = Theme.of(context);
    final int totalExercises = detail.days.fold<int>(
      0,
      (int sum, ProgramDay d) => sum + d.exercises.length,
    );

    return PageBody(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: [
          Text(
            program.displayName(context),
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (program.localizedDescription(context, detail.days.length)
              case final description?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(description, style: AppTypography.caption(theme)),
            ),
          const SizedBox(height: AppSpacing.xl),
          StatStrip(
            stats: <Stat>[
              Stat(
                label: context.l10n.programDays,
                value: '${detail.days.length}',
                emphasis: true,
              ),
              Stat(label: context.l10n.statExercises, value: '$totalExercises'),
              Stat(
                label: context.l10n.programType,
                value: program.isBuiltIn
                    ? context.l10n.programBuiltIn
                    : context.l10n.programCustom,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(
            title: context.l10n.programDays,
            subtitle: context.l10n.programDaysSubtitle,
          ),
          if (detail.days.isEmpty)
            EmptyState(
              icon: Icons.event_busy,
              title: context.l10n.programNoDays,
              message: context.l10n.programNoDaysMessage,
            )
          else
            for (int i = 0; i < detail.days.length; i++) ...[
              _DayCard(
                day: detail.days[i],
                position: i + 1,
                onStart: () => _startDay(context, ref, detail.days[i]),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
        ],
      ),
    );
  }

  Future<void> _startDay(
    BuildContext context,
    WidgetRef ref,
    ProgramDay day,
  ) async {
    if (ref.read(activeWorkoutProvider) != null) {
      final bool? replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.programWorkoutInProgress),
          content: Text(context.l10n.programWorkoutInProgressBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.actionCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.programDiscardAndStart),
            ),
          ],
        ),
      );
      if (replace != true || !context.mounted) return;
      await ref.read(activeWorkoutProvider.notifier).discard();
      if (!context.mounted) return;
    }

    final notifier = ref.read(activeWorkoutProvider.notifier);
    await notifier.startFromTemplate([
      for (final exercise in day.exercises)
        TemplateExerciseInput(
          exerciseId: exercise.exerciseId,
          name: exercise.displayName(context),
          targetSets: exercise.targetSets,
          isTimeBased: exercise.isTimeBased,
          supersetGroupId: exercise.supersetGroupId,
          targetReps: exercise.targetReps,
        ),
    ]);
    if (context.mounted) {
      unawaited(context.pushNamed(Routes.activeWorkoutName));
    }
  }
}

/// Minimum width for a content-sized button sitting next to Row siblings.
const double _inlineButtonMinWidth = 64;

class _DayCard extends StatelessWidget {
  const _DayCard({
    required this.day,
    required this.position,
    required this.onStart,
  });

  final ProgramDay day;

  /// 1-based ordinal shown in the leading chip.
  final int position;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final List<String?> labels = supersetLabels(
      [for (final exercise in day.exercises) exercise.supersetGroupId],
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: AppSpacing.xl,
                  height: AppSpacing.xl,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$position',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      day.displayDayName(context),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      context.l10n.exerciseCount(day.exercises.length),
                      style: AppTypography.caption(theme),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.tonal(
                // `AppTheme`'s filledButtonTheme sets `minimumSize:
                // Size.fromHeight(...)` — i.e. an *infinite*-width
                // minimum, correct for the full-width CTA buttons it was
                // designed for, but fatal here: as a Row's non-Expanded
                // child, this button already gets an unbounded max-width
                // from the Row itself, and the two infinities combine
                // into a real, 100%-reproducible layout crash
                // (`BoxConstraints forces an infinite width`). Any
                // content-sized button next to other Row siblings needs
                // this override, not just full-width ones.
                style: FilledButton.styleFrom(
                  minimumSize: const Size(
                    _inlineButtonMinWidth,
                    AppSpacing.minTapTarget,
                  ),
                ),
                onPressed: day.exercises.isEmpty ? null : onStart,
                child: Text(context.l10n.programStart),
              ),
            ],
          ),
          if (day.exercises.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < day.exercises.length; i++)
              _DayExerciseLine(
                exercise: day.exercises[i],
                label: labels[i],
                isRunStart: labels[i] != null &&
                    (i == 0 ||
                        day.exercises[i - 1].supersetGroupId !=
                            day.exercises[i].supersetGroupId),
              ),
          ],
        ],
      ),
    );
  }
}

/// One exercise line in a read-only program day, with a superset letter and
/// a "SUPERSET" marker at the start of each contiguous group.
///
/// Tapping it opens the exercise's how-to sheet. The row is at least
/// [AppSpacing.minTapTarget] tall so each line is its own full-size target
/// rather than a thin strip of text.
class _DayExerciseLine extends StatelessWidget {
  const _DayExerciseLine({
    required this.exercise,
    required this.label,
    required this.isRunStart,
  });

  final ProgramDayExercise exercise;
  final String? label;
  final bool isRunStart;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final String name = exercise.displayName(context);
    return ExerciseInfoTapTarget(
      exerciseId: exercise.exerciseId,
      child: _buildLine(context, theme, scheme, name),
    );
  }

  Widget _buildLine(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    String name,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          if (label != null)
            _DaySupersetChip(label: label!)
          else
            Icon(
              Icons.fitness_center,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (isRunStart)
                  Text(
                    context.l10n.programSuperset,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: scheme.primary,
                    ),
                  ),
                Text(name, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            exercise.targetReps == null
                ? context.l10n.programTargetSets(exercise.targetSets)
                : '${exercise.targetSets} × ${exercise.targetReps}',
            style: AppTypography.numeric(
              theme.textTheme.bodySmall ?? const TextStyle(),
            ).copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(width: AppSpacing.sm),
          ExerciseInfoIcon(exerciseName: name),
        ],
      ),
    );
  }
}

class _DaySupersetChip extends StatelessWidget {
  const _DaySupersetChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      width: AppSpacing.lg,
      height: AppSpacing.lg,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
