import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/watch/domain/featured_pick.dart';

GameState _game(String id) =>
    GameState(id: id, receivedAt: DateTime(2026, 8, 23));

void main() {
  group('pickFeaturedId', () {
    test('with nothing pinned, the biggest pool leads', () {
      expect(pickFeaturedId([_game('a'), _game('b')], null), 'a');
    });

    test('an empty feed features nothing', () {
      expect(pickFeaturedId([], null), isNull);
      expect(pickFeaturedId([], 'a'), isNull);
    });

    test('the pinned board keeps the slot even once it is outranked', () {
      expect(pickFeaturedId([_game('a'), _game('b')], 'b'), 'b');
    });

    test('a pinned board that has left the feed hands the slot over', () {
      expect(pickFeaturedId([_game('a'), _game('b')], 'gone'), 'a');
    });
  });
}
