import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

/// Overlays the live snapshot onto a server-filtered page.
///
/// The page decides *which* boards are shown — it is the only thing that has
/// seen past the snapshot's cap. The snapshot decides *what they look like*: it
/// is five seconds old at worst and carries the moving parts (position, clocks,
/// headcount) that a page fetched a minute ago no longer has right.
///
/// Pure so it is tested rather than reasoned about inside a widget.
List<GameState> mergeLive(IList<GameState> snapshot, List<GameState> listed) {
  final fresh = {
    for (final game in snapshot)
      if (game.id != null) game.id!: game,
  };

  return [for (final game in listed) fresh[game.id] ?? game];
}
