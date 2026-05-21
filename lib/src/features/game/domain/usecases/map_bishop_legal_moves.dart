import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';

class MapBishopLegalMovesUseCase {
  const MapBishopLegalMovesUseCase();

  IMap<String, ISet<String>> call(bishop.Game game) =>
      game.algebraicMoves().fold(IMap(), (map, move) {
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
