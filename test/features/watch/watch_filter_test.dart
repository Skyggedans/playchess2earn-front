import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';

void main() {
  group('poolMatches', () {
    test('any accepts every pool', () {
      expect(poolMatches(WatchPool.any, 0), isTrue);
      expect(poolMatches(WatchPool.any, 5000), isTrue);
    });

    test('small is a pool below 50', () {
      expect(poolMatches(WatchPool.small, 49), isTrue);
      expect(poolMatches(WatchPool.small, 50), isFalse);
    });

    test('medium is the inclusive 50–200 band', () {
      expect(poolMatches(WatchPool.medium, 50), isTrue);
      expect(poolMatches(WatchPool.medium, 200), isTrue);
      expect(poolMatches(WatchPool.medium, 49), isFalse);
      expect(poolMatches(WatchPool.medium, 201), isFalse);
    });

    test('large is a pool above 200', () {
      expect(poolMatches(WatchPool.large, 201), isTrue);
      expect(poolMatches(WatchPool.large, 200), isFalse);
    });
  });

  group('ratingMatches', () {
    test('any accepts everything, including an unknown rating', () {
      expect(ratingMatches(WatchRating.any, null), isTrue);
      expect(ratingMatches(WatchRating.any, 800), isTrue);
    });

    test('a floor rejects a null rating', () {
      expect(ratingMatches(WatchRating.r1300, null), isFalse);
      expect(ratingMatches(WatchRating.r1450, null), isFalse);
    });

    test('a floor is inclusive of its threshold', () {
      expect(ratingMatches(WatchRating.r1300, 1300), isTrue);
      expect(ratingMatches(WatchRating.r1300, 1299), isFalse);
      expect(ratingMatches(WatchRating.r1450, 1450), isTrue);
      expect(ratingMatches(WatchRating.r1450, 1449), isFalse);
    });
  });
}
