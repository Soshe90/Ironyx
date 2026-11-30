import '../../../core/database/daos/workout_dao.dart';

/// Fewest sessions a monthly rate is quoted from.
const int minTrendSessions = 4;

/// Shortest stretch of days a monthly rate is quoted from.
const int minTrendSpanDays = 14;

class LinearTrend {
  const LinearTrend(
      {required this.slopeKgPerMonth,
      required this.interceptKg,
      required this.pointCount,
      required this.spanDays});
  final double slopeKgPerMonth;
  final double interceptKg;
  final int pointCount;

  /// Whole days from the first point to the last.
  final int spanDays;

  /// Whether the slope may be shown as a rate per month.
  ///
  /// A line through two points always fits, and a rate per month taken
  /// from a few days multiplies whatever happened in them: 2.5 kg more
  /// three days later is "+25 kg/month". So it needs [minTrendSessions]
  /// sessions, the fewest that can disagree with a straight line, spread
  /// over [minTrendSpanDays] days, so that the month is extrapolated from
  /// at least half of one. Both are reasoned, not measured on logged data.
  bool get isReliable =>
      pointCount >= minTrendSessions && spanDays >= minTrendSpanDays;
}

/// Least-squares trend over elapsed days. Returns null for fewer than two
/// distinct dates; callers should avoid presenting a confident trend for a
/// very small sample (see [LinearTrend.isReliable]).
LinearTrend? linearTrend(List<OneRMSeriesPoint> points) {
  if (points.length < 2) return null;
  final ordered = [...points]..sort((a, b) => a.date.compareTo(b.date));
  final origin = ordered.first.date;
  final xs = [
    for (final point in ordered)
      point.date.difference(origin).inMinutes / 1440.0 / 30.4375
  ];
  final ys = [for (final point in ordered) point.estimated1RM];
  final xMean = xs.reduce((a, b) => a + b) / xs.length;
  final yMean = ys.reduce((a, b) => a + b) / ys.length;
  var numerator = 0.0;
  var denominator = 0.0;
  for (var i = 0; i < xs.length; i++) {
    numerator += (xs[i] - xMean) * (ys[i] - yMean);
    denominator += (xs[i] - xMean) * (xs[i] - xMean);
  }
  if (denominator == 0) return null;
  return LinearTrend(
      slopeKgPerMonth: numerator / denominator,
      interceptKg: yMean - (numerator / denominator) * xMean,
      pointCount: points.length,
      spanDays: ordered.last.date.difference(origin).inDays);
}

class RelativeStrength {
  const RelativeStrength(
      {required this.exerciseId,
      required this.exerciseName,
      required this.oneRmKg,
      required this.bodyWeightKg,
      required this.measuredAt});
  final String exerciseId;
  final String exerciseName;
  final double oneRmKg;
  final double bodyWeightKg;
  final DateTime measuredAt;
  double get ratio => oneRmKg / bodyWeightKg;
}
