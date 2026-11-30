import 'package:flutter_test/flutter_test.dart';
import 'package:ironyx/core/database/daos/workout_dao.dart';
import 'package:ironyx/features/progress/domain/strength_analytics.dart';

void main() {
  test('fits a positive monthly e1RM trend', () {
    final start = DateTime.utc(2026, 1, 1);
    final trend = linearTrend([
      OneRMSeriesPoint(date: start, estimated1RM: 100),
      OneRMSeriesPoint(date: DateTime.utc(2026, 2, 1), estimated1RM: 102),
      OneRMSeriesPoint(date: DateTime.utc(2026, 3, 1), estimated1RM: 104),
      OneRMSeriesPoint(date: DateTime.utc(2026, 4, 1), estimated1RM: 106),
    ]);
    expect(trend, isNotNull);
    expect(trend!.slopeKgPerMonth, closeTo(2, .1));
    expect(trend.isReliable, isTrue);
  });

  test('does not invent a slope for a single point or same date', () {
    expect(
        linearTrend([
          OneRMSeriesPoint(date: DateTime.utc(2026, 1, 1), estimated1RM: 100),
        ]),
        isNull);
    expect(
        linearTrend([
          OneRMSeriesPoint(date: DateTime.utc(2026, 1, 1), estimated1RM: 100),
          OneRMSeriesPoint(date: DateTime.utc(2026, 1, 1), estimated1RM: 110),
        ]),
        isNull);
  });

  group('whether a monthly rate may be quoted', () {
    OneRMSeriesPoint at(int day, double kg) => OneRMSeriesPoint(
          date: DateTime.utc(2026, 1, 1).add(Duration(days: day)),
          estimated1RM: kg,
        );

    test('two sessions three days apart are not a monthly trend', () {
      // 2.5 kg in three days extrapolates to about 25 kg a month.
      final LinearTrend trend = linearTrend([at(0, 100), at(3, 102.5)])!;
      expect(trend.slopeKgPerMonth, greaterThan(20));
      expect(trend.isReliable, isFalse);
    });

    test('four sessions inside one week are not either', () {
      final LinearTrend trend =
          linearTrend([at(0, 100), at(2, 101), at(4, 102), at(6, 103)])!;
      expect(trend.spanDays, 6);
      expect(trend.isReliable, isFalse);
    });

    test('three sessions over two months are too few', () {
      expect(
        linearTrend([at(0, 100), at(30, 102), at(60, 104)])!.isReliable,
        isFalse,
      );
    });

    test('four sessions over two weeks are enough', () {
      final LinearTrend trend =
          linearTrend([at(0, 100), at(5, 101), at(10, 102), at(14, 103)])!;
      expect(trend.spanDays, 14);
      expect(trend.isReliable, isTrue);
    });

    test('the span is measured whatever order the points arrive in', () {
      final LinearTrend trend =
          linearTrend([at(14, 103), at(0, 100), at(10, 102), at(5, 101)])!;
      expect(trend.spanDays, 14);
      expect(trend.slopeKgPerMonth, greaterThan(0));
    });
  });
}
