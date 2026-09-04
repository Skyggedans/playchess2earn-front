import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_performance_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/user_performance.dart';
import 'package:playchess2earn/src/features/user/domain/enums/performance_period.dart';

/// A body shaped exactly like `GamePerformanceDto` serialises it — epoch millis
/// for the two bounds, the uppercase enum name for the period, and the
/// deliberately-absent keys left out rather than sent as zero.
Map<String, dynamic> _body({
  Map<String, dynamic> overrides = const {},
  List<Map<String, dynamic>>? chart,
}) => {
  'userId': 42,
  'period': 'WEEK',
  'windowStart': 1787443200000,
  'windowEnd': 1788048000000,
  'net': 124.5,
  'previousNet': 105.0,
  'netPct': 18,
  'games': 42,
  'wins': 26,
  'losses': 14,
  'draws': 2,
  'ratingDelta': 38,
  'rating': 1263,
  'nextTitle': 'CM',
  'nextTitleRating': 1900,
  'biggestWin': 50.0,
  'currentWinStreak': 4,
  'bestWinStreak': 7,
  'chart':
      chart ??
      [
        {'startAt': 1787443200000, 'net': 22.0},
        {'startAt': 1787529600000, 'net': -14.0},
      ],
  ...overrides,
};

void main() {
  group('the performance wire model', () {
    test('decodes the two window bounds from epoch millis', () {
      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(_body()),
      );

      expect(
        performance.windowStart,
        DateTime.fromMillisecondsSinceEpoch(1787443200000),
      );
      expect(
        performance.windowEnd,
        DateTime.fromMillisecondsSinceEpoch(1788048000000),
      );
    });

    test('decodes the period from its wire name', () {
      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(_body(overrides: {'period': 'MONTH'})),
      );

      expect(performance.period, PerformancePeriod.month);
    });

    test('falls back to the week on a period it has never heard of', () {
      // A server that grows a fourth window should not blank an old client's
      // panel; it should keep answering the question it can answer.
      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(_body(overrides: {'period': 'YEAR'})),
      );

      expect(performance.period, PerformancePeriod.week);
    });

    test('keeps an absent comparison absent rather than calling it zero', () {
      final body = _body()..remove('netPct');

      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(body),
      );

      expect(performance.netPct, isNull);
    });

    test('keeps an absent biggest win and next title absent', () {
      final body = _body()
        ..remove('biggestWin')
        ..remove('nextTitle')
        ..remove('nextTitleRating');

      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(body),
      );

      expect(performance.biggestWin, isNull);
      expect(performance.nextTitle, isNull);
      expect(performance.nextTitleRating, isNull);
    });

    test('carries the chart in the order it arrived, decoded', () {
      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(_body()),
      );

      expect(performance.chart, hasLength(2));
      expect(
        performance.chart.first.startAt,
        DateTime.fromMillisecondsSinceEpoch(1787443200000),
      );
      expect(performance.chart.map((bucket) => bucket.net), [22.0, -14.0]);
    });

    test('carries the counts and the streaks straight across', () {
      final performance = userPerformanceModelToEntity(
        UserPerformanceModel.fromJson(_body()),
      );

      expect(performance.games, 42);
      expect(performance.wins, 26);
      expect(performance.losses, 14);
      expect(performance.draws, 2);
      expect(performance.currentWinStreak, 4);
      expect(performance.bestWinStreak, 7);
      expect(performance.rating, 1263);
      expect(performance.ratingDelta, 38);
    });
  });
}
