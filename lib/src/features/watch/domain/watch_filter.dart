import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Prize-pool bucket for the Watch filters. The pool is the winner-takes-all
/// prize — twice a player's stake.
enum WatchPool { any, small, medium, large }

/// Combined-rating floor for the Watch filters (average of both players).
enum WatchRating { any, r1300, r1450 }

/// The Watch hub's client-side filter state, applied over the public live-games
/// snapshot. [variant] `null` is the leading "All" chip.
typedef WatchFilters = ({
  GameVariant? variant,
  WatchPool pool,
  WatchRating rating,
});

const WatchFilters watchFiltersNone = (
  variant: null,
  pool: WatchPool.any,
  rating: WatchRating.any,
);

/// The prize pool of a live game — twice the per-player stake, or 0 when the
/// lobby record (and thus the stake) is unknown.
int gamePool(GameState game) {
  final lobby = game.lobbyGame;

  if (lobby == null) return 0;

  return moneyToDouble(lobby.bet).round() * 2;
}

/// The average of both players' ratings, or null when either is unknown.
int? averageRating(GameState game) {
  final white = game.lobbyGame?.whitePlayer?.rating;
  final black = game.lobbyGame?.blackPlayer?.rating;

  if (white == null || black == null) return null;

  return ((white + black) / 2).round();
}

/// Filters the public live-games snapshot down to the boards that match the
/// selected [filters]. Pure — the page renders the result and the tests pin it.
/// Games without an id or fen (not yet renderable) are always dropped.
Iterable<GameState> applyWatchFilters(
  Iterable<GameState> games,
  WatchFilters filters,
) {
  return games
      .where((g) => g.id != null && g.fen != null)
      .where(
        (g) =>
            filters.variant == null || g.lobbyGame?.variant == filters.variant,
      )
      .where((g) => poolMatches(filters.pool, gamePool(g)))
      .where((g) => ratingMatches(filters.rating, averageRating(g)));
}

/// Whether a prize [pool] falls inside the selected [bucket].
bool poolMatches(WatchPool bucket, int pool) {
  return switch (bucket) {
    .any => true,
    .small => pool < 50,
    .medium => pool >= 50 && pool <= 200,
    .large => pool > 200,
  };
}

/// Whether an average [rating] clears the selected [floor]. A null rating never
/// clears a non-`any` floor.
bool ratingMatches(WatchRating floor, int? rating) {
  return switch (floor) {
    .any => true,
    .r1300 => rating != null && rating >= 1300,
    .r1450 => rating != null && rating >= 1450,
  };
}
