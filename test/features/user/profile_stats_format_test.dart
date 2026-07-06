import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_stats_format.dart';

void main() {
  const minute = 60 * 1000;
  const hour = 60 * minute;
  const day = 24 * hour;

  group('formatPlayedTime', () {
    test('days + hours when a day or more', () {
      expect(formatPlayedTime(17 * day + 13 * hour), '17 d 13 h');
      expect(formatPlayedTime(1 * day), '1 d 0 h');
    });

    test('hours + minutes when under a day', () {
      expect(formatPlayedTime(13 * hour + 20 * minute), '13 h 20 m');
    });

    test('minutes only when under an hour', () {
      expect(formatPlayedTime(20 * minute), '20 m');
      expect(formatPlayedTime(0), '0 m');
    });

    test('sub-minute rounds down to 0 m', () {
      expect(formatPlayedTime(59 * 1000), '0 m');
    });
  });

  group('completedPct', () {
    test('rounds the finished share to a whole percent', () {
      expect(completedPct(96, 100), '96%');
      expect(completedPct(2, 3), '67%');
      expect(completedPct(5, 5), '100%');
    });

    test('em dash when no ended games', () {
      expect(completedPct(0, 0), '—');
      expect(completedPct(null, null), '—');
      expect(completedPct(3, null), '—');
    });

    test('treats a null numerator as zero', () {
      expect(completedPct(null, 4), '0%');
    });
  });
}
