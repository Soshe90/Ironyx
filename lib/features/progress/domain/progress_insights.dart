import '../../../core/database/daos/workout_dao.dart';
import '../../../core/formatters/date_formatters.dart';
import '../../../core/formatters/week_start.dart';
import 'balance_bands.dart';
import 'consistency_calculators.dart';

enum InsightSeverity { actionable, negative, positive }

enum InsightTarget { strength, volume, muscles, consistency, balance }

enum InsightKind {
  strengthChange,
  consistencySlipping,
  volumeTrendingDown,
  neglectedMuscle,
  balanceOff,
}

/// Which side of which ratio is ahead, for [InsightKind.balanceOff].
enum BalanceSide { pushAhead, pullAhead, upperAhead, lowerAhead }

enum InsightDirection { up, down }

/// Days since the first workout after which an empty list of insights means
/// there is nothing to report, not that there is too little to go on. The
/// weekly rules need four finished weeks. Until 2026-12-17 someone who had
/// trained for years was told to keep logging "to unlock" insights.
const int insightHistoryDays = 28;

/// Locale-neutral data for one ranked progress conclusion.
///
/// User-facing sentences are built in the presentation layer so each locale
/// can control word order, grammar, and plural forms independently.
class ProgressInsight {
  const ProgressInsight({
    required this.severity,
    required this.target,
    required this.kind,
    this.subjectId,
    this.subjectName,
    this.direction,
    this.percentage,
    this.currentBestKg,
    this.averageSessionsPerWeek,
    this.sinceFirstSession = false,
    this.balanceSide,
    this.aheadSets,
    this.behindSets,
  });

  final InsightSeverity severity;
  final InsightTarget target;
  final InsightKind kind;

  /// Id of the exercise or muscle group [subjectName] names, so the
  /// presentation layer can show the name in the user's language. The name
  /// itself is the stored English one.
  final String? subjectId;
  final String? subjectName;
  final InsightDirection? direction;
  final int? percentage;
  final double? currentBestKg;
  final double? averageSessionsPerWeek;

  /// For a strength change: the comparison is with the lift's first
  /// session (see `StrengthChange.comparedWithFirstSession`).
  final bool sinceFirstSession;

  /// For a balance insight: the side that is ahead, and the sets on it
  /// and on the side behind.
  final BalanceSide? balanceSide;
  final int? aheadSets;
  final int? behindSets;
}

/// Smallest change in a lift's estimated 1RM that the insights mention.
///
/// Set to the smallest real step a lifter takes, worked out from the
/// estimate's own formula rather than picked by feel. Under Epley, one
/// more rep at the same weight raises the estimate by 1 / (30 + reps):
/// 2.9% going from five reps to six, 2.6% from nine to ten. One 2.5 kg
/// plate jump on a 100 kg lift is the same 2.5%. So anything from 2.5% up
/// can be a real extra rep or a real heavier bar, and is worth a
/// sentence; below it is mostly rounding (the estimate is printed to the
/// whole kilogram, about 1% of a 100 kg lift), which is how "Bench is up
/// 1%" came to be presented as a finding.
///
/// Derived, not measured on logged data: revisit it if real histories
/// show insights that are noise, or real progress that stays silent.
const double minInsightStrengthChange = 0.025;

/// Builds a small, ranked set of conclusions from already-loaded analytics.
/// Every rule has a data threshold so sparse history stays silent.
///
/// Personal records are not among them: the hero card states the count
/// directly above, and an insight repeating it said nothing new.
///
/// [weekStart] and [utcOffset] have to be the ones the weekly series were
/// bucketed with, so that the week in progress (found from [now]) names a
/// bucket that exists in them. The weekly rules leave that week out: it
/// is unfinished, so on a Monday it held almost nothing and every series
/// looked as if it had just fallen off.
List<ProgressInsight> buildProgressInsights({
  required List<StrengthChange> strengthChanges,
  required List<WeeklyVolume> volume,
  required List<WorkoutFrequency> frequency,
  required List<MuscleGroupVolume> currentMuscleVolume,
  required List<MuscleGroupVolume> previousMuscleVolume,
  WeekStart weekStart = WeekStart.monday,
  Duration utcOffset = Duration.zero,
  DateTime? now,
  DateTime? rangeStart,
  DateTime? firstWorkoutAt,
  BalanceRatios? balance,
}) {
  final insights = <ProgressInsight>[];
  final DateTime currentWeek = DateFormatters.weekBucketStart(
    now ?? DateTime.now(),
    weekStart: weekStart,
    utcOffset: utcOffset,
  );
  final List<WeeklyVolume> finishedVolume = <WeeklyVolume>[
    for (final w in volume)
      if (w.weekStart != currentWeek) w,
  ];
  final List<WorkoutFrequency> finishedFrequency = <WorkoutFrequency>[
    for (final w in frequency)
      if (w.weekStart != currentWeek) w,
  ];

  final movers = strengthChanges.where((row) => row.change != null).toList();
  if (movers.length >= 2) {
    movers.sort((a, b) => b.change!.abs().compareTo(a.change!.abs()));
    final mover = movers.first;
    final change = mover.change!;
    // The biggest mover is below the threshold, so every lift is.
    if (change.abs() >= minInsightStrengthChange) {
      insights.add(
        ProgressInsight(
          severity:
              change < 0 ? InsightSeverity.negative : InsightSeverity.positive,
          target: InsightTarget.strength,
          kind: InsightKind.strengthChange,
          subjectId: mover.exerciseId,
          subjectName: mover.exerciseName,
          direction: change < 0 ? InsightDirection.down : InsightDirection.up,
          percentage: (change.abs() * 100).round(),
          currentBestKg: mover.currentBestKg,
          sinceFirstSession: mover.comparedWithFirstSession,
        ),
      );
    }
  }

  // `frequency` is zero-filled from the selected range's nominal start
  // (see `WorkoutDao._fillWeekGaps`), so it can contain weeks that
  // pre-date the user's first-ever workout for anyone whose training
  // history is shorter than the range. Averaging over those inflates
  // "slipping" for someone who simply hasn't been training as long as a
  // 3- or 12-month range — mirrors the same clamp in
  // `calculateConsistency`. Assumed ascending by weekStart, matching every
  // DAO stream this function is fed from; not re-sorted here so a caller
  // passing rows in DAO order never risks an unstable sort on tied weeks.
  //
  // Unless training began before the range (see `trainedBeforeRange`):
  // then the empty weeks are a break, which is exactly what this insight
  // is for, and every finished week counts except the first, which starts
  // before the range and so holds only some of its sessions.
  final List<WorkoutFrequency> eligibleWeeks;
  if (trainedBeforeRange(
      rangeStart: rangeStart, firstWorkoutAt: firstWorkoutAt)) {
    eligibleWeeks = <WorkoutFrequency>[
      for (final (int i, WorkoutFrequency w) in finishedFrequency.indexed)
        if (i > 0 || !rangeStart!.isAfter(w.weekStart)) w,
    ];
  } else {
    final firstActiveWeek =
        finishedFrequency.indexWhere((week) => week.workoutCount > 0);
    eligibleWeeks = firstActiveWeek == -1
        ? const <WorkoutFrequency>[]
        : finishedFrequency.sublist(firstActiveWeek);
  }
  if (eligibleWeeks.length >= 4) {
    final active = eligibleWeeks.where((week) => week.workoutCount > 0).length;
    final average =
        eligibleWeeks.fold<int>(0, (sum, week) => sum + week.workoutCount) /
            eligibleWeeks.length;
    if (active >= 2 && average < 1) {
      insights.add(
        ProgressInsight(
          severity: InsightSeverity.negative,
          target: InsightTarget.consistency,
          kind: InsightKind.consistencySlipping,
          averageSessionsPerWeek: average,
        ),
      );
    }
  }

  // The same weeks as the consistency rule above, for the same reason. On
  // a range longer than the user's history, the weeks before the first
  // workout filled the earlier half with zeros and silenced this rule:
  // thirteen workouts read "65% lower" under 3 months and all-time, and
  // nothing at all under 12 months (seen with real data on the phone).
  final List<WeeklyVolume> eligibleVolume;
  if (trainedBeforeRange(
      rangeStart: rangeStart, firstWorkoutAt: firstWorkoutAt)) {
    eligibleVolume = <WeeklyVolume>[
      for (final (int i, WeeklyVolume w) in finishedVolume.indexed)
        if (i > 0 || !rangeStart!.isAfter(w.weekStart)) w,
    ];
  } else {
    final firstActiveWeek =
        finishedVolume.indexWhere((week) => week.totalVolumeKg > 0);
    eligibleVolume = firstActiveWeek == -1
        ? const <WeeklyVolume>[]
        : finishedVolume.sublist(firstActiveWeek);
  }
  if (eligibleVolume.length >= 4) {
    // Averages per week, not sums. The halves are only the same length
    // when the count is even: over five weeks the later half has three
    // against two, so as sums a steady 100 a week read as a rise, and a
    // fall from 100 to 70 a week (210 against 200) as no change.
    final int midpoint = eligibleVolume.length ~/ 2;
    final double earlier = eligibleVolume
            .take(midpoint)
            .fold<double>(0, (sum, row) => sum + row.totalVolumeKg) /
        midpoint;
    final double recent = eligibleVolume
            .skip(midpoint)
            .fold<double>(0, (sum, row) => sum + row.totalVolumeKg) /
        (eligibleVolume.length - midpoint);
    if (earlier > 0 && recent < earlier * .8) {
      insights.add(
        ProgressInsight(
          severity: InsightSeverity.negative,
          target: InsightTarget.volume,
          kind: InsightKind.volumeTrendingDown,
          percentage: ((1 - recent / earlier) * 100).round(),
        ),
      );
    }
  }

  // Only while something was trained in the range. With nothing trained
  // every group is under a tenth of what it was, and the largest of them
  // was named as neglected: a month off read "Legs has been neglected".
  // That is a break, which the consistency and volume rules report.
  final bool trainedInRange =
      currentMuscleVolume.any((row) => row.totalVolumeKg > 0);
  final neglected = !trainedInRange
      ? const <MuscleGroupVolume>[]
      : previousMuscleVolume.where((old) => old.totalVolumeKg > 0).where((old) {
          final current = currentMuscleVolume
              .where((row) => row.muscleId == old.muscleId)
              .fold<double>(0, (sum, row) => sum + row.totalVolumeKg);
          return current < old.totalVolumeKg * .1;
        }).toList();
  if (neglected.isNotEmpty) {
    final group = neglected.first;
    insights.add(
      ProgressInsight(
        severity: InsightSeverity.actionable,
        target: InsightTarget.muscles,
        kind: InsightKind.neglectedMuscle,
        subjectId: group.muscleId,
        subjectName: group.muscleName,
      ),
    );
  }

  // The balance card marks a ratio "outside reference band", and until
  // 2026-12-01 no insight said so: push/pull at 1.41 (82 sets to 58) sat
  // there unremarked on a real phone. Same bands as the card.
  if (balance != null) {
    void offBand({
      required int first,
      required int second,
      required double low,
      required double high,
      required BalanceSide firstAhead,
      required BalanceSide secondAhead,
    }) {
      if (second == 0 || first + second < minBalanceInsightSets) return;
      final double ratio = first / second;
      if (inBalanceBand(ratio, low, high)) return;
      if (ratio > high) {
        insights.add(ProgressInsight(
          severity: InsightSeverity.actionable,
          target: InsightTarget.balance,
          kind: InsightKind.balanceOff,
          balanceSide: firstAhead,
          aheadSets: first,
          behindSets: second,
        ));
      } else {
        insights.add(ProgressInsight(
          severity: InsightSeverity.actionable,
          target: InsightTarget.balance,
          kind: InsightKind.balanceOff,
          balanceSide: secondAhead,
          aheadSets: second,
          behindSets: first,
        ));
      }
    }

    offBand(
      first: balance.pushSets,
      second: balance.pullSets,
      low: pushPullBandLow,
      high: pushPullBandHigh,
      firstAhead: BalanceSide.pushAhead,
      secondAhead: BalanceSide.pullAhead,
    );
    offBand(
      first: balance.upperSets,
      second: balance.lowerSets,
      low: upperLowerBandLow,
      high: upperLowerBandHigh,
      firstAhead: BalanceSide.upperAhead,
      secondAhead: BalanceSide.lowerAhead,
    );
  }

  const severityRank = {
    InsightSeverity.actionable: 0,
    InsightSeverity.negative: 1,
    InsightSeverity.positive: 2,
  };
  insights.sort(
    (a, b) => severityRank[a.severity]!.compareTo(severityRank[b.severity]!),
  );
  return insights.take(4).toList();
}
