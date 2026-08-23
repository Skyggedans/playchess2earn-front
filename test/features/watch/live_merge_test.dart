import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';
import 'package:playchess2earn/src/features/watch/domain/live_merge.dart';

GameState _game(String id, {String? fen, int? viewers}) => GameState(
  id: id,
  receivedAt: DateTime(2026, 8, 23),
  fen: fen,
  viewers: viewers,
);

void main() {
  group('mergeLive', () {
    test('the page decides which boards, the snapshot how they look', () {
      final merged = mergeLive(IList([_game('a', fen: 'fresh', viewers: 12)]), [
        _game('a', fen: 'stale'),
        _game('b', fen: 'stale'),
      ]);

      expect(merged.map((g) => g.id), ['a', 'b']);
      expect(merged.first.fen, 'fresh');
      expect(merged.first.viewers, 12);
    });

    test('a board the snapshot never carried survives as listed', () {
      final merged = mergeLive(const IListConst([]), [_game('b', fen: 'page')]);

      expect(merged.single.fen, 'page');
    });

    test('a board the page did not list is not added back', () {
      final merged = mergeLive(IList([_game('a'), _game('z')]), [_game('a')]);

      expect(merged.map((g) => g.id), ['a']);
    });

    test('the page order is the order shown', () {
      final merged = mergeLive(IList([_game('c'), _game('a')]), [
        _game('a'),
        _game('b'),
        _game('c'),
      ]);

      expect(merged.map((g) => g.id), ['a', 'b', 'c']);
    });
  });

  group('WatchQuery.isDefault', () {
    test('an untouched filter bar needs no request', () {
      expect(const WatchQuery().isDefault, isTrue);
    });

    test('any narrowing at all does', () {
      expect(const WatchQuery(variant: .atomic).isDefault, isFalse);
      expect(const WatchQuery(pool: .large).isDefault, isFalse);
      expect(const WatchQuery(rating: .r1300).isDefault, isFalse);
      expect(const WatchQuery(page: 1).isDefault, isFalse);
    });
  });
}
