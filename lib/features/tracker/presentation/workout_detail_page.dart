import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/daos/workout_dao.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/database/tables/workout_sets.dart';
import '../../../core/error_reporting.dart';
import '../../../core/formatters/date_formatters.dart';
import '../../../core/formatters/unit_formatters.dart';
import '../../../core/formatters/weight_unit_controller.dart';
import '../../../core/l10n/l10n_extension.dart';
import '../../../core/router/routes.dart';
import '../../../core/set_volume.dart';
import '../../../core/superset_grouping.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/page_body.dart';
import '../../../core/widgets/pr_badge.dart';
import '../../../core/widgets/stat_strip.dart';
import '../../../core/widgets/trend_badge.dart';
import '../../library/domain/exercise_catalogue_l10n.dart';
import '../../library/presentation/widgets/exercise_detail_sheet.dart';
import '../../progress/domain/progress_providers.dart';

/// Read-only summary of a saved workout, with edit and delete actions.
class WorkoutDetailPage extends ConsumerStatefulWidget {
  const WorkoutDetailPage({required this.workoutId, super.key});

  final String workoutId;

  @override
  ConsumerState<WorkoutDetailPage> createState() => _WorkoutDetailPageState();
}

class _WorkoutDetailPageState extends ConsumerState<WorkoutDetailPage> {
  /// What was last shown. The page follows the database, so a deleted
  /// workout is gone while the page is still sliding away: it is drawn from
  /// this until then, not as "Workout not found".
  WorkoutWithDetails? _shown;
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final String workoutId = widget.workoutId;
    final detailAsync = ref.watch(workoutDetailProvider(workoutId));
    final AppLocalizations l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workoutDetailTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.workoutEditTooltip,
            onPressed: () => context.pushNamed(
              Routes.workoutEditName,
              pathParameters: {'id': workoutId},
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.workoutDeleteTooltip,
            onPressed: _deleting ? null : () => _confirmDelete(context),
          ),
        ],
      ),
      body: detailAsync.when(
        data: (WorkoutWithDetails? current) {
          if (current != null) _shown = current;
          final WorkoutWithDetails? details =
              current ?? (_deleting ? _shown : null);
          if (details == null) {
            return EmptyState(
              icon: Icons.search_off,
              title: l10n.workoutNotFound,
              message: l10n.workoutNotFoundMessage,
            );
          }
          return _WorkoutDetailBody(details: details, workoutId: workoutId);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          title: l10n.workoutLoadFailed,
          details: error.toString(),
          onRetry: () => ref.invalidate(workoutDetailProvider(workoutId)),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final AppLocalizations l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.workoutDeleteConfirmTitle),
        content: Text(l10n.workoutDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(workoutDaoProvider).deleteWorkout(widget.workoutId);
      if (context.mounted) context.pop();
    } on Object catch (error, stackTrace) {
      reportError(error, stackTrace, context: 'WorkoutDetailPage.delete');
      if (!context.mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.workoutDeleteFailed)),
      );
    }
  }
}

class _WorkoutDetailBody extends ConsumerWidget {
  const _WorkoutDetailBody({required this.details, required this.workoutId});

  final WorkoutWithDetails details;
  final String workoutId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;
    final DateFormatters dates = DateFormatters.of(context);
    final workout = details.workout;
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);
    final Map<String, String> slugsById = ref.watch(exerciseSlugsByIdProvider);
    final bool isPr = ref
            .watch(personalRecordWorkoutIdsProvider)
            .value
            ?.contains(workoutId) ??
        false;
    final List<String?> supersetLabelsForWorkout = supersetLabels(
      [for (final exercise in details.exercises) exercise.supersetGroupId],
    );

    return PageBody(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  dates.relativeDay(workout.startedAt),
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (isPr) const PrBadge(),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.workoutDateTime(
              dates.full(workout.startedAt),
              workout.hasRecordedTime
                  ? dates.time(workout.startedAt)
                  : l10n.trackerImportedWorkout,
            ),
            style: AppTypography.caption(theme),
          ),
          const SizedBox(height: AppSpacing.xl),
          StatStrip(
            stats: <Stat>[
              // Sets in place of "0 kg", as in the history.
              if (workout.totalVolumeKg > 0)
                Stat(
                  label: l10n.statVolume,
                  value: UnitFormatters.volume(
                      workout.totalVolumeKg, unit, context.l10n),
                  emphasis: true,
                )
              else
                Stat(
                  label: l10n.statSets,
                  value: '${_completedSets(details)}',
                  emphasis: true,
                ),
              Stat(
                label: l10n.statDuration,
                value: workout.durationSeconds == null
                    ? '—'
                    : UnitFormatters.durationShort(
                        Duration(seconds: workout.durationSeconds!),
                        context.l10n,
                      ),
              ),
              Stat(
                label: l10n.statExercises,
                value: '${details.exercises.length}',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          for (var i = 0; i < details.exercises.length; i++)
            _ExerciseBreakdown(
              exerciseId: details.exercises[i].exerciseId,
              workoutId: workoutId,
              name: localizedExerciseName(
                context,
                slugsById,
                details.exercises[i].exerciseId,
                details.exerciseNames[details.exercises[i].id] ??
                    l10n.workoutUnknownExercise,
              ),
              sets: details.setsByExercise[details.exercises[i].id] ??
                  const <WorkoutSet>[],
              unit: unit,
              supersetLabel: supersetLabelsForWorkout[i],
              isRunStart: supersetLabelsForWorkout[i] != null &&
                  (i == 0 ||
                      details.exercises[i - 1].supersetGroupId !=
                          details.exercises[i].supersetGroupId),
            ),
        ],
      ),
    );
  }

  static int _completedSets(WorkoutWithDetails details) =>
      details.setsByExercise.values
          .expand((List<WorkoutSet> sets) => sets)
          .where((WorkoutSet set) => set.isCompleted)
          .length;
}

/// One exercise's logged sets, led by its best set and how that compares
/// to the best the user had managed before this workout.
///
/// Volume is kept but demoted: it measures work done, not performance, so
/// it cannot answer "am I improving" — the top set and its estimated 1RM
/// can, and that is what a lifter actually tracks.
class _ExerciseBreakdown extends ConsumerWidget {
  const _ExerciseBreakdown({
    required this.exerciseId,
    required this.workoutId,
    required this.name,
    required this.sets,
    required this.unit,
    this.supersetLabel,
    this.isRunStart = false,
  });

  final String exerciseId;
  final String workoutId;
  final String name;
  final List<WorkoutSet> sets;
  final WeightUnit unit;

  /// Letter ("A", "B", …) shown next to the name for a superset member.
  final String? supersetLabel;

  /// Whether this exercise begins a superset run (shows the "SUPERSET" tag).
  final bool isRunStart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    // Working volume only, so these per-exercise figures add up to the
    // workout's stored `totalVolumeKg` in the header. `save` folds an
    // exercise-level warm-up flag into each set's, so the set flag alone
    // is enough here.
    final double volumeKg = sets
        .where((WorkoutSet s) => s.isCompleted && !s.isWarmup)
        .fold<double>(
            0, (double t, WorkoutSet s) => t + setVolumeKg(s.weightKg, s.reps));

    final ExercisePerformance? performance = ref
        .watch(workoutPerformanceProvider(workoutId))
        .value
        ?.where((ExercisePerformance p) => p.exerciseId == exerciseId)
        .firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  // The heading, not the whole card, opens the how-to sheet:
                  // the set lines below are read, not acted on, and a
                  // card-wide target would fold them into one button label.
                  child: ExerciseInfoTapTarget(
                    exerciseId: exerciseId,
                    child: _buildHeading(context, theme, scheme),
                  ),
                ),
                if (performance != null && performance.isPersonalRecord)
                  const PrBadge(),
              ],
            ),
            if (performance != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              _TopSet(performance: performance, unit: unit),
            ],
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: AppSpacing.md),
            for (int i = 0; i < sets.length; i++)
              _SetLine(index: i + 1, set: sets[i], unit: unit),
            if (volumeKg > 0) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.workoutVolumeLine(
                  UnitFormatters.volume(volumeKg, unit, context.l10n),
                ),
                style: AppTypography.caption(theme),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeading(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (isRunStart)
          Text(
            context.l10n.draftSuperset,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: scheme.primary,
            ),
          ),
        Row(
          children: <Widget>[
            if (supersetLabel != null) ...<Widget>[
              Container(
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
                    supersetLabel!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            // Flexible, not Expanded, so the icon sits beside the name
            // (as on the live session card) instead of beside the PR badge.
            Flexible(
              child: Text(
                name,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            ExerciseInfoIcon(exerciseName: name),
          ],
        ),
      ],
    );
  }
}

/// Headline performance for one exercise: the best set, its estimated 1RM,
/// and the change against the lift's previous best.
class _TopSet extends StatelessWidget {
  const _TopSet({required this.performance, required this.unit});

  final ExercisePerformance performance;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final double? change = performance.change;

    final TrendDirection? trend = change == null
        ? null
        : change > 0
            ? TrendDirection.up
            : change < 0
                ? TrendDirection.down
                : TrendDirection.flat;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.l10n.workoutTopSet,
          style: AppTypography.eyebrow(theme),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: <Widget>[
            Flexible(
              child: Text(
                UnitFormatters.setLine(
                  performance.bestWeightKg,
                  performance.bestReps,
                  unit,
                  context.l10n,
                ),
                style: AppTypography.cardMetric(
                  scheme,
                  size: AppTypography.metricSizeMd,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trend != null) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              TrendBadge(
                direction: trend,
                label: '${(change!.abs() * 100).round()}%',
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          performance.isFirstTime
              ? context.l10n.workoutFirstTimeLogged(
                  UnitFormatters.estimate(
                      performance.bestOneRmKg, unit, context.l10n),
                )
              : context.l10n.workoutOneRmWithPrevious(
                  UnitFormatters.estimate(
                      performance.bestOneRmKg, unit, context.l10n),
                  UnitFormatters.estimate(
                      performance.previousBestKg!, unit, context.l10n),
                ),
          style: AppTypography.caption(theme),
        ),
      ],
    );
  }
}

class _SetLine extends StatelessWidget {
  const _SetLine({
    required this.index,
    required this.set,
    required this.unit,
  });

  final int index;
  final WorkoutSet set;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool done = set.isCompleted;
    final AppLocalizations l10n = context.l10n;
    final String completion =
        done ? l10n.workoutSetCompleted : l10n.workoutSetNotCompleted;
    final String warmup = set.isWarmup ? l10n.workoutSetWarmup : '';
    final String work = UnitFormatters.setWork(
      kg: set.weightKg,
      reps: set.reps,
      durationSeconds: set.durationSeconds,
      unit: unit,
      l10n: l10n,
    );
    // Entered per set, and shown nowhere on this page before.
    final String effort = <String>[
      if (set.rpeTimes10 case final int rpe)
        l10n.workoutSetRpe(UnitFormatters.plain(rpe / 10)),
      if (set.restSeconds case final int rest)
        l10n.workoutSetRest(UnitFormatters.duration(Duration(seconds: rest))),
    ].join(' · ');

    return Semantics(
      label: <String>[
        set.weightKg != 0 && set.reps > 0
            ? l10n.workoutSetSemantic(
                index,
                UnitFormatters.weight(set.weightKg, unit, l10n),
                set.reps,
                completion,
                warmup,
              )
            : l10n.workoutSetSemanticPlain(index, work, completion, warmup),
        if (effort.isNotEmpty) effort,
      ].join(l10n.listSeparator),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: AppSpacing.xl,
                child: Text(
                  '$index',
                  style: AppTypography.numeric(
                    theme.textTheme.bodyMedium ?? const TextStyle(),
                  ).copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 16,
                color: done ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.sm),
              // Wraps: the set, its warm-up mark and its effort do not all
              // fit on one line at a large text size.
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      work,
                      style: AppTypography.numeric(
                        theme.textTheme.bodyMedium ?? const TextStyle(),
                      ),
                    ),
                    if (set.isWarmup)
                      Text(
                        l10n.workoutWarmupLabel,
                        style: AppTypography.eyebrow(theme),
                      ),
                    if (effort.isNotEmpty)
                      Text(effort, style: AppTypography.caption(theme)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
