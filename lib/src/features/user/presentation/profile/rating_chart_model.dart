import 'dart:math' as math;

import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';

/// The periods the rating card offers (EG-812). [days] is the window the chart
/// and the activity strip both cover, today included; [isWeekly] folds the
/// strip into weeks where a bar a day would be too thin to read.
enum RatingRange {
  days30(days: 30, isWeekly: false, isMonthly: false),
  months3(days: 91, isWeekly: false, isMonthly: false),
  months6(days: 182, isWeekly: true, isMonthly: true),
  year(days: 365, isWeekly: true, isMonthly: true);

  const RatingRange({
    required this.days,
    required this.isWeekly,
    required this.isMonthly,
  });

  final int days;
  final bool isWeekly;

  /// Whether the x-axis is labelled by month rather than by day.
  final bool isMonthly;
}

/// Midnight UTC of the day [time] falls on.
///
/// Every day on the card is a UTC day, because the server buckets the activity
/// strip in UTC: a rating point drawn on the viewer's local day would sit over
/// the wrong bar for anyone far enough from Greenwich.
DateTime utcDay(DateTime time) {
  final utc = time.toUtc();

  return DateTime.utc(utc.year, utc.month, utc.day);
}

/// The run of UTC days the card shows: [days] of them, ending on [last].
class RatingWindow {
  const RatingWindow({required this.first, required this.days});

  /// The [range]'s window, ending today.
  factory RatingWindow.ending(DateTime now, RatingRange range) {
    final today = utcDay(now);

    return RatingWindow(
      first: today.subtract(Duration(days: range.days - 1)),
      days: range.days,
    );
  }

  final DateTime first;
  final int days;

  DateTime get last => dayAt(days - 1);

  /// The window's [index]th day. `DateTime.utc` normalises an overflowing day,
  /// and UTC has no daylight saving to make a day 23 hours long.
  DateTime dayAt(int index) =>
      DateTime.utc(first.year, first.month, first.day + index);

  /// Which of the window's days [day] is — negative before it, `days` or more
  /// after it.
  int indexOf(DateTime day) => utcDay(day).difference(first).inDays;

  @override
  bool operator ==(Object other) =>
      other is RatingWindow && other.first == first && other.days == days;

  @override
  int get hashCode => Object.hash(first, days);
}

/// A day the player had rated games in one category: where the rating closed
/// that day, how many games moved it, and by how much.
typedef RatingDayPoint = ({
  DateTime day,
  int rating,
  int games,

  /// Against the close of the day before; null for the first rated games
  /// there have ever been, which have no rating before them on record.
  int? change,
});

/// A category's history cut to [window]: the rating it entered the window on,
/// if it had one, and a point per day it was played in the window.
({int? baseline, List<RatingDayPoint> points}) ratingDays(
  List<RatingHistoryPoint> history,
  RatingWindow window,
) {
  final sorted = [...history]..sort((a, b) => a.at.compareTo(b.at));
  final before = sorted.where((p) => window.indexOf(p.at) < 0);
  final baseline = before.isEmpty ? null : before.last.rating;

  final byDay = <DateTime, List<RatingHistoryPoint>>{};

  for (final point in sorted.where((p) => window.indexOf(p.at) >= 0)) {
    (byDay[utcDay(point.at)] ??= []).add(point);
  }

  final points = <RatingDayPoint>[];

  for (final MapEntry(key: day, value: games) in byDay.entries) {
    final previous = points.isEmpty ? baseline : points.last.rating;

    points.add((
      day: day,
      rating: games.last.rating,
      games: games.length,
      change: previous == null ? null : games.last.rating - previous,
    ));
  }

  return (baseline: baseline, points: points);
}

/// How far a category moved over the window: from where it entered it — or,
/// first rated inside it, from its first close — to [current]. Null when it
/// has no rating to start from.
int? periodChange({
  required int? baseline,
  required List<RatingDayPoint> points,
  required int current,
}) {
  final start = baseline ?? points.firstOrNull?.rating;

  return start == null ? null : current - start;
}

/// A y-axis: its bounds and the distance between its ticks.
typedef RatingAxis = ({int min, int max, int step});

const List<int> _niceSteps = [5, 10, 20, 25, 50, 100, 200, 250, 500, 1000];

/// An axis fitted to [values] — the data the chart is drawing, not a fixed
/// band: a 60-point rise drawn on an 800–1800 axis is a flat line.
///
/// Padded by 15% of the span (at least 8 points) so the line never runs
/// along the frame, and rounded out to a step that gives four or five ticks.
RatingAxis fitRatingAxis(Iterable<int> values) {
  final lo = values.reduce(math.min);
  final hi = values.reduce(math.max);
  final margin = math.max((hi - lo) * 0.15, 8.0);
  final rawMin = lo - margin;
  final rawMax = hi + margin;
  final step = _niceSteps.firstWhere(
    (s) => (rawMax - rawMin) / s <= 5,
    orElse: () => _niceSteps.last,
  );

  return (
    min: (rawMin / step).floor() * step,
    max: (rawMax / step).ceil() * step,
    step: step,
  );
}

/// The ticks along the x-axis for [range]: a week apart for 30 days, two
/// weeks for three months — both counted back from today, so today always
/// carries one — and the first of each month for the longer periods.
List<DateTime> ratingTicks(RatingRange range, RatingWindow window) {
  if (range.isMonthly) {
    return List.generate(
      window.days,
      window.dayAt,
    ).where((d) => d.day == 1).toList();
  }

  final every = range == .days30 ? 7 : 14;

  return List.generate(
    (window.days - 1) ~/ every + 1,
    (k) => window.dayAt(window.days - 1 - k * every),
  ).reversed.toList();
}

/// One bar of the activity strip: [days] consecutive days from [start].
typedef ActivityBucket = ({
  DateTime start,
  int days,
  int staked,
  int rated,
  int casual,
});

extension ActivityBucketTotal on ActivityBucket {
  int get total => staked + rated + casual;
}

/// The strip's bars over [window]: one a day, or with [isWeekly] one per
/// seven days counted back from today, the oldest bar taking whatever is left
/// over. Every day of the window is in exactly one bar, so a bar's share of
/// the strip is its share of the chart's x-axis.
List<ActivityBucket> activityBuckets(
  List<DailyActivity> activity,
  RatingWindow window, {
  required bool isWeekly,
}) {
  final byDay = {for (final a in activity) utcDay(a.day): a};
  final width = isWeekly ? 7 : 1;
  final count = (window.days + width - 1) ~/ width;

  return List.generate(count, (k) {
    final end = window.days - (count - 1 - k) * width;
    final start = math.max(0, end - width);
    final days = List.generate(
      end - start,
      (i) => byDay[window.dayAt(start + i)],
    ).nonNulls;

    return (
      start: window.dayAt(start),
      days: end - start,
      staked: days.fold(0, (sum, d) => sum + d.staked),
      rated: days.fold(0, (sum, d) => sum + d.rated),
      casual: days.fold(0, (sum, d) => sum + d.casual),
    );
  });
}
