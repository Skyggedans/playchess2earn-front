import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

void main() {
  group('fmtWait', () {
    test('a span is written the way the whole app writes one', () {
      // Lifted out of the lobby so the puzzle hub's ⏳ and the lobby's waiting
      // column cannot round the same wait two different ways.
      expect(fmtWait(0), '0s');
      expect(fmtWait(43), '43s');
      expect(fmtWait(60), '1m 00s');
      expect(fmtWait(523), '8m 43s');
      expect(fmtWait(3600 + 7 * 60), '1h 07m');
    });
  });

  group('formatCompactCount', () {
    test('counts under a thousand are written out', () {
      expect(formatCompactCount(0), '0');
      expect(formatCompactCount(23), '23');
      expect(formatCompactCount(999), '999');
    });

    test('thousands carry one decimal and a lowercase k', () {
      expect(formatCompactCount(1000), '1.0k');
      expect(formatCompactCount(1843), '1.8k');
      expect(formatCompactCount(8400), '8.4k');
    });

    test('past ten thousand the decimal stops earning its place', () {
      expect(formatCompactCount(12400), '12k');
      expect(formatCompactCount(1284000), '1284k');
    });
  });

  group('relativeTimeBucket', () {
    // The arithmetic only, with no words in it: the ladder is shared between
    // the notification feed and a profile's presence line, and each of those
    // says it in its own vocabulary.
    final now = DateTime(2026, 10, 29, 14, 0);

    RelativeTime bucket(DateTime at) => relativeTimeBucket(at, now: now);

    test('inside the minute it is just now', () {
      expect(bucket(now), (RelativeTimeUnit.justNow, 0));
      expect(bucket(now.subtract(const Duration(seconds: 59))), (
        RelativeTimeUnit.justNow,
        0,
      ));
    });

    test(
      'a device clock ahead of the server reads as just now, never ahead',
      () {
        expect(bucket(now.add(const Duration(minutes: 20))), (
          RelativeTimeUnit.justNow,
          0,
        ));
      },
    );

    test('minutes up to the hour', () {
      expect(bucket(now.subtract(const Duration(minutes: 1))), (
        RelativeTimeUnit.minutes,
        1,
      ));
      expect(bucket(now.subtract(const Duration(minutes: 59))), (
        RelativeTimeUnit.minutes,
        59,
      ));
    });

    test('hours up to the day', () {
      expect(bucket(now.subtract(const Duration(minutes: 60))), (
        RelativeTimeUnit.hours,
        1,
      ));
      expect(bucket(now.subtract(const Duration(hours: 23, minutes: 59))), (
        RelativeTimeUnit.hours,
        23,
      ));
    });

    test('a day back on the calendar is yesterday', () {
      expect(bucket(now.subtract(const Duration(hours: 24))), (
        RelativeTimeUnit.yesterday,
        1,
      ));
      expect(bucket(DateTime(2026, 10, 28, 2)), (
        RelativeTimeUnit.yesterday,
        1,
      ));
    });

    test('late last night, an hour ago, is an hour ago and not yesterday', () {
      // Elapsed time wins below a day: at half past midnight, something from
      // 23:30 is "1 h", which is what the reader means by it.
      expect(
        relativeTimeBucket(
          DateTime(2026, 10, 28, 23, 30),
          now: DateTime(2026, 10, 29, 0, 30),
        ),
        (RelativeTimeUnit.hours, 1),
      );
    });

    test('days are counted on the calendar, not in multiples of 24 hours', () {
      // 39 hours back is two days ago to the person reading it, even though
      // the duration divides to one.
      expect(bucket(DateTime(2026, 10, 27, 23)), (RelativeTimeUnit.days, 2));
      expect(bucket(DateTime(2026, 10, 23, 14)), (RelativeTimeUnit.days, 6));
    });

    test('past a week it is a date, not a countdown', () {
      expect(bucket(DateTime(2026, 10, 22, 14)), (RelativeTimeUnit.onDate, 0));
      expect(bucket(DateTime(2025, 1, 3)), (RelativeTimeUnit.onDate, 0));
    });
  });
}
