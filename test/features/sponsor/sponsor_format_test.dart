import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

void main() {
  group('money', () {
    test('thousands are grouped, as the design writes them', () {
      expect(formatSponsorMoney(24500), '24,500');
      expect(formatSponsorMoney(1500.5), '1,500.50');
    });

    test('a small whole amount is left alone', () {
      expect(formatSponsorMoney(500), '500');
      expect(formatSponsorMoney(0), '0');
    });
  });

  group('counts', () {
    test('a count is grouped the same way money is', () {
      expect(formatSponsorCount(8420), '8,420');
      expect(formatSponsorCount(12), '12');
    });
  });

  group('time left', () {
    final now = DateTime.utc(2026, 10, 13, 12);

    test('under an hour reads in minutes', () {
      expect(
        formatTimeLeft(now.add(const Duration(minutes: 23)), now),
        '23 min',
      );
    });

    test('a part-minute rounds up rather than claiming none is left', () {
      expect(
        formatTimeLeft(now.add(const Duration(seconds: 30)), now),
        '1 min',
      );
    });

    test('an hour or more reads in hours and minutes', () {
      expect(
        formatTimeLeft(now.add(const Duration(minutes: 65)), now),
        '1 h 5 min',
      );
      expect(formatTimeLeft(now.add(const Duration(hours: 2)), now), '2 h');
    });

    test('an end already passed has no time left to print', () {
      expect(formatTimeLeft(now, now), isNull);
      expect(
        formatTimeLeft(now.subtract(const Duration(minutes: 1)), now),
        isNull,
      );
    });
  });
}
