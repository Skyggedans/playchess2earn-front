import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

void main() {
  group('time control', () {
    test('is written the way chess sites write it', () {
      expect(formatTimeControl(180000, 0), '3+0');
      expect(formatTimeControl(600000, 5000), '10+5');
    });

    test('a half-minute base keeps its fraction', () {
      expect(formatTimeControl(30000, 0), '0.5+0');
    });
  });

  group('duration', () {
    test('under an hour reads in minutes', () {
      expect(formatDuration(const Duration(minutes: 45)), '45 min');
    });

    test('a whole number of hours drops the minutes', () {
      expect(formatDuration(const Duration(hours: 2)), '2h');
    });

    test('otherwise both parts are shown', () {
      expect(formatDuration(const Duration(minutes: 80)), '1h 20 min');
    });
  });

  group('countdown', () {
    test('under an hour is mm:ss', () {
      expect(formatCountdown(const Duration(minutes: 12, seconds: 3)), '12:03');
    });

    test('over an hour gains the hours', () {
      expect(
        formatCountdown(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '1:02:03',
      );
    });

    test('an overdue clock reads as finished, never counts backwards', () {
      expect(formatCountdown(const Duration(seconds: -30)), '00:00');
    });
  });

  group('money', () {
    test('a whole amount loses its trailing zeros', () {
      expect(formatMoney(500), '500');
    });

    test('cents survive', () {
      expect(formatMoney(22.56), '22.56');
    });

    test('thousands are grouped, as the design writes them', () {
      expect(formatMoney(1500), '1,500');
      expect(formatMoney(24500.5), '24,500.50');
    });
  });
}
