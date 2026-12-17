/// The Insights card at the top of the Progress page.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_providers.dart';
import '../../../../core/formatters/unit_formatters.dart';
import '../../../../core/formatters/week_start_controller.dart';
import '../../../../core/formatters/weight_unit_controller.dart';
import '../../../../core/l10n/l10n_extension.dart';
import '../../../../core/services/clock.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../library/domain/exercise_catalogue_l10n.dart';
import '../../domain/progress_insights.dart';
import '../../domain/progress_providers.dart';
import '../../domain/progress_summaries.dart';
import '../widgets/progress_charts.dart';
import '../widgets/progress_visuals.dart';

class InsightsSection extends ConsumerWidget {
  const InsightsSection({super.key, required this.range, this.onOpen});
  final ProgressRange range;

  /// Makes each insight a button that asks for the part of the page it is
  /// about. Null leaves them plain.
  final ValueChanged<InsightTarget>? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strength = ref.watch(strengthChangeProvider(range));
    final volume = ref.watch(weeklyVolumeSeriesProvider(range));
    final frequency = ref.watch(workoutFrequencySeriesProvider(range));
    final muscles = ref.watch(muscleGroupSeriesProvider(range));
    final previousMuscles = ref.watch(previousMuscleGroupSeriesProvider(range));
    final balance = ref.watch(balanceRatiosProvider(range));
    final WeightUnit unit = ref.watch(weightUnitControllerProvider);
    final Map<String, String> slugsById = ref.watch(exerciseSlugsByIdProvider);

    if (strength.isLoading ||
        volume.isLoading ||
        frequency.isLoading ||
        muscles.isLoading ||
        previousMuscles.isLoading ||
        balance.isLoading) {
      return const ProgressChartLoading();
    }
    Object? error;
    for (final value in [
      strength,
      volume,
      frequency,
      muscles,
      previousMuscles,
      balance,
    ]) {
      if (value.hasError) {
        error = value.error;
        break;
      }
    }
    if (error != null) {
      return ProgressChartError(
        error: error,
        onRetry: () {
          ref.invalidate(strengthChangeProvider(range));
          ref.invalidate(weeklyVolumeSeriesProvider(range));
          ref.invalidate(workoutFrequencySeriesProvider(range));
          ref.invalidate(muscleGroupSeriesProvider(range));
          ref.invalidate(previousMuscleGroupSeriesProvider(range));
          ref.invalidate(balanceRatiosProvider(range));
        },
      );
    }

    final insights = buildProgressInsights(
      strengthChanges: strength.value ?? const [],
      volume: volume.value ?? const [],
      frequency: frequency.value ?? const [],
      currentMuscleVolume: muscles.value ?? const [],
      previousMuscleVolume: previousMuscles.value ?? const [],
      // The same week settings the series were bucketed with.
      weekStart: ref.watch(weekStartControllerProvider),
      utcOffset: ref.watch(todayProvider).timeZoneOffset,
      now: ref.watch(localNowProvider),
      rangeStart: ref.watch(progressSinceProvider(range)),
      firstWorkoutAt: ref.watch(firstWorkoutAtProvider).value,
      balance: balance.value,
    );
    return Semantics(
      container: true,
      label: context.l10n.progressInsightsSemantic,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.progressInsightsTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            if (insights.isEmpty)
              Text(
                _emptyMessage(
                  context.l10n,
                  workouts: summarizeWeeklyFrequency(
                    frequency.value ?? const [],
                  ).workouts,
                  firstWorkoutAt: ref.watch(firstWorkoutAtProvider).value,
                  now: ref.watch(localNowProvider),
                ),
                style: AppTypography.caption(Theme.of(context)),
              )
            else
              for (final insight in insights)
                _InsightTile(
                  insight: insight,
                  unit: unit,
                  // The insight carries the stored English name; show the
                  // user's language, as every other card on the page does.
                  subjectName: switch ((insight.kind, insight.subjectId)) {
                    (InsightKind.strengthChange, final String id) =>
                      localizedExerciseName(
                        context,
                        slugsById,
                        id,
                        insight.subjectName ?? '',
                      ),
                    (InsightKind.neglectedMuscle, final String id) =>
                      localizedMuscleName(
                        context,
                        id,
                        insight.subjectName ?? '',
                      ),
                    _ => insight.subjectName,
                  },
                  onTap: onOpen == null ? null : () => onOpen!(insight.target),
                ),
          ],
        ),
      ),
    );
  }
}

/// Why there are no insights: nothing trained in the range, too short a
/// history, or a history with nothing to flag in it.
String _emptyMessage(
  AppLocalizations l10n, {
  required int workouts,
  required DateTime? firstWorkoutAt,
  required DateTime now,
}) {
  if (workouts == 0) return l10n.progressInsightsNoWorkouts;
  final bool enough = firstWorkoutAt != null &&
      now.difference(firstWorkoutAt).inDays >= insightHistoryDays;
  return enough ? l10n.progressInsightsQuiet : l10n.progressInsightsEmpty;
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.insight,
    required this.unit,
    required this.subjectName,
    this.onTap,
  });

  /// Shows the section this insight is about. Null leaves the tile plain.
  final VoidCallback? onTap;

  final ProgressInsight insight;
  final WeightUnit unit;

  /// The insight's exercise or muscle group, already in the user's language.
  final String? subjectName;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final String target = switch (insight.target) {
      InsightTarget.strength => l10n.progressInsightTargetStrength,
      InsightTarget.volume => l10n.progressInsightTargetVolume,
      InsightTarget.muscles => l10n.progressInsightTargetMuscles,
      InsightTarget.consistency => l10n.progressInsightTargetConsistency,
      InsightTarget.balance => l10n.progressInsightTargetBalance,
    };
    final ({String headline, String figure}) text = switch (insight.kind) {
      InsightKind.strengthChange => (
          headline: (insight.sinceFirstSession
              ? l10n.progressInsightStrengthSinceFirstHeadline
              : l10n.progressInsightStrengthHeadline)(
            insight.direction!.name,
            subjectName!,
            insight.percentage!,
          ),
          figure: l10n.progressInsightStrengthFigure(
            UnitFormatters.estimate(insight.currentBestKg!, unit, context.l10n),
          ),
        ),
      InsightKind.consistencySlipping => (
          headline: l10n.progressInsightConsistencyHeadline,
          figure: l10n.progressInsightConsistencyFigure(
            // Rounded down: the headline says "less than once a week", and
            // 0.96 printed as "1.0" would contradict it.
            UnitFormatters.oneDecimal(
              (insight.averageSessionsPerWeek! * 10).floorToDouble() / 10,
            ),
          ),
        ),
      InsightKind.volumeTrendingDown => (
          headline: l10n.progressInsightVolumeHeadline,
          figure: l10n.progressInsightVolumeFigure(insight.percentage!),
        ),
      InsightKind.neglectedMuscle => (
          headline: l10n.progressInsightNeglectedHeadline(subjectName!),
          figure: l10n.progressInsightNeglectedFigure,
        ),
      InsightKind.balanceOff => (
          headline:
              l10n.progressInsightBalanceHeadline(insight.balanceSide!.name),
          figure: l10n.progressInsightBalanceFigure(
            insight.aheadSets!,
            insight.behindSets!,
          ),
        ),
    };
    final ThemeData theme = Theme.of(context);
    final bool light = theme.brightness == Brightness.light;
    // Gains green, slips red, and a prompt to act in the brand colour
    // rather than a third alarm hue.
    final (IconData icon, Color color) = switch (insight.severity) {
      InsightSeverity.actionable => (
          Icons.flag_rounded,
          theme.colorScheme.primary,
        ),
      InsightSeverity.negative => (
          Icons.trending_down_rounded,
          light ? AppColors.lossInkLight : AppColors.loss,
        ),
      _ => (
          Icons.trending_up_rounded,
          light ? AppColors.gainInkLight : AppColors.gain,
        ),
    };
    return Semantics(
      container: true,
      label: l10n.progressInsightSemantic(
        text.headline,
        text.figure,
        target,
      ),
      // On this node, since the InkWell's own semantics are excluded.
      button: onTap != null,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ProgressIconChip(icon: icon, color: color),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(text.headline, style: theme.textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.progressInsightSubtitle(text.figure, target),
                        style: AppTypography.caption(theme),
                      ),
                    ],
                  ),
                ),
                if (onTap != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
