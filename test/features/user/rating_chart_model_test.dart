import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/rating_chart_model.dart';

/// "Today" for every case here: a Tuesday, so the week ticks are easy to read.
final DateTime _now = DateTime.utc(2026, 11, 24, 10);

RatingHistoryPoint _at(String iso, int rating) =>
    RatingHistoryPoint(rating: rating, at: DateTime.parse(iso));

void main() {
  group('the window', () {
    test('ends today and covers exactly the period, in UTC days', () {
      final window = RatingWindow.ending(_now, .days30);

      expect(window.first, DateTime.utc(2026, 10, 26));
      expect(window.last, DateTime.utc(2026, 11, 24));
      expect(window.indexOf(DateTime.utc(2026, 11, 24, 23, 59)), 29);
      expect(window.indexOf(DateTime.utc(2026, 10, 25, 23, 59)), -1);
    });
  });

  group('rating points', () {
    test('a day with rated games is one point, closing where the day did', () {
      final window = RatingWindow.ending(_now, .days30);

      final days = ratingDays([
        _at('2026-10-01T12:00:00Z', 1600),
        _at('2026-11-20T09:00:00Z', 1610),
        _at('2026-11-20T21:00:00Z', 1622),
        _at('2026-11-22T10:00:00Z', 1615),
      ], window);

      expect(days.baseline, 1600);
      expect(days.points, [
        (day: DateTime.utc(2026, 11, 20), rating: 1622, games: 2, change: 22),
        (day: DateTime.utc(2026, 11, 22), rating: 1615, games: 1, change: -7),
      ]);
    });

    test('days are cut at UTC midnight, the same as the activity strip', () {
      final window = RatingWindow.ending(_now, .days30);

      final days = ratingDays([
        _at('2026-11-20T23:30:00Z', 1610),
        _at('2026-11-21T00:30:00Z', 1620),
      ], window);

      expect(days.points.map((p) => p.day), [
        DateTime.utc(2026, 11, 20),
        DateTime.utc(2026, 11, 21),
      ]);
    });

    test('the first rated games ever have no change to report', () {
      final days = ratingDays([
        _at('2026-11-20T09:00:00Z', 1540),
      ], RatingWindow.ending(_now, .days30));

      expect(days.baseline, isNull);
      expect(days.points.single.change, isNull);
    });

    test(
      'the change over the period runs from where it entered the window',
      () {
        final window = RatingWindow.ending(_now, .days30);
        final entered = ratingDays([
          _at('2026-09-01T12:00:00Z', 1666),
          _at('2026-11-20T12:00:00Z', 1726),
        ], window);

        expect(
          periodChange(
            baseline: entered.baseline,
            points: entered.points,
            current: 1726,
          ),
          60,
        );

        final fresh = ratingDays([
          _at('2026-11-10T12:00:00Z', 1520),
          _at('2026-11-20T12:00:00Z', 1508),
        ], window);

        expect(
          periodChange(
            baseline: fresh.baseline,
            points: fresh.points,
            current: 1508,
          ),
          -12,
        );
      },
    );
  });

  group('the y-axis', () {
    test('fits the data instead of a fixed 800-1800 band', () {
      final axis = fitRatingAxis([1666, 1690, 1726]);

      expect(axis.min, greaterThan(1600));
      expect(axis.min, lessThan(1666));
      expect(axis.max, greaterThan(1726));
      expect(axis.max, lessThan(1800));
      // A margin either side, so the line never runs along the frame.
      expect(1666 - axis.min, greaterThanOrEqualTo(8));
      expect(axis.max - 1726, greaterThanOrEqualTo(8));
    });

    test('ticks on a round step, four or five of them', () {
      final axis = fitRatingAxis([1666, 1726]);
      final ticks = (axis.max - axis.min) ~/ axis.step + 1;

      expect([5, 10, 20, 25, 50, 100], contains(axis.step));
      expect(axis.min % axis.step, 0);
      expect(ticks, inInclusiveRange(4, 6));
    });

    test('a single value still gets a band around it', () {
      final axis = fitRatingAxis([1500]);

      expect(axis.min, lessThan(1500));
      expect(axis.max, greaterThan(1500));
    });
  });

  group('the x-axis', () {
    test('30 days ticks weekly, back from today', () {
      final ticks = ratingTicks(.days30, RatingWindow.ending(_now, .days30));

      expect(ticks.last, DateTime.utc(2026, 11, 24));
      expect(ticks.length, 5);
      expect(
        ticks
            .skip(1)
            .indexed
            .every((e) => e.$2.difference(ticks[e.$1]).inDays == 7),
        isTrue,
      );
    });

    test('3 months ticks every two weeks', () {
      final ticks = ratingTicks(.months3, RatingWindow.ending(_now, .months3));

      expect(ticks.last, DateTime.utc(2026, 11, 24));
      expect(ticks[1].difference(ticks[0]).inDays, 14);
    });

    test('the longer periods tick on the first of each month', () {
      final ticks = ratingTicks(.year, RatingWindow.ending(_now, .year));

      expect(ticks.every((d) => d.day == 1), isTrue);
      expect(ticks.length, 12);
    });
  });

  group('the activity strip', () {
    final activity = [
      DailyActivity(
        day: DateTime.utc(2026, 11, 20),
        staked: 2,
        rated: 1,
        casual: 3,
      ),
      DailyActivity(
        day: DateTime.utc(2026, 11, 24),
        staked: 0,
        rated: 0,
        casual: 4,
      ),
    ];

    test('has a bar for every day, played or not, split by kind', () {
      final window = RatingWindow.ending(_now, .days30);
      final bars = activityBuckets(activity, window, isWeekly: false);

      expect(bars.length, 30);
      expect(bars.where((b) => b.total > 0).length, 2);

      final day = bars.firstWhere((b) => b.start == DateTime.utc(2026, 11, 20));

      expect((day.staked, day.rated, day.casual), (2, 1, 3));
      expect(bars.last.casual, 4);
    });

    test('folds into weeks for the long periods without losing a day', () {
      final window = RatingWindow.ending(_now, .months6);
      final bars = activityBuckets(activity, window, isWeekly: true);

      expect(bars.fold(0, (sum, b) => sum + b.days), window.days);
      expect(bars.last.days, 7);
      expect(bars.last.start, DateTime.utc(2026, 11, 18));
      expect(bars.last.staked, 2);
      expect(bars.last.casual, 7);
    });
  });
}
