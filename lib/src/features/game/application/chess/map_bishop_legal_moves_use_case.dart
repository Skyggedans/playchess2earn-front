import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';

class MapBishopLegalMovesUseCase {
  const MapBishopLegalMovesUseCase();

  /// The squares each piece on the board may move to. A drop (`p@e4`) has
  /// no square to move from and is not in the map — the drops are
  /// `MapBishopLegalDropsUseCase`'s. Pass [legal] when the position's legal
  /// moves are already at hand; they are not cheap.
  IMap<String, ISet<String>> call(
    bishop.Game game, [
    List<bishop.Move>? legal,
  ]) => (legal ?? legalMovesOf(game))
      .map(game.toAlgebraic)
      .where((move) => !move.contains('@'))
      .fold(IMap(), (map, move) {
        final fromSquare = move.substring(0, 2);
        final toSquare = move.substring(2, 4);

        return map
            .putIfAbsent(fromSquare, () => ISet())
            .map(
              (from, tos) => from == fromSquare
                  ? MapEntry(from, tos.add(toSquare))
                  : MapEntry(from, tos),
            );
      });
}
