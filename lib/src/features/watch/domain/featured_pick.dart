import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

/// Which board the hub features, kept stable across snapshots.
///
/// The live feed republishes every five seconds and re-ranks as stakes and
/// clocks move, so "biggest pool right now" would hand the hero slot to a
/// different game mid-sentence — and the featured board owns a chat with a
/// STOMP subscription, which would be torn down and rebuilt each time. So the
/// current pick is held for as long as it is still live, and only a board that
/// has left the feed gives the slot up.
///
/// [byPool] is the renderable snapshot ordered by prize pool, biggest first.
String? pickFeaturedId(List<GameState> byPool, String? pinnedId) {
  if (pinnedId != null && byPool.any((g) => g.id == pinnedId)) return pinnedId;

  return byPool.isEmpty ? null : byPool.first.id;
}
