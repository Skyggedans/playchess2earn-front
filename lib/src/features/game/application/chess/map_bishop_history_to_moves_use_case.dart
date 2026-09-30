import 'package:bishop/bishop.dart' as bishop;
import 'package:collection/collection.dart';
import 'package:dot_cast/dot_cast.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';

class MapBishopHistoryToMovesUseCase {
  const MapBishopHistoryToMovesUseCase();

  IList<Move> call(bishop.Game bishopGame) {
    final statesWithMoves = bishopGame.history
        .where((state) => state.move != null)
        .toList();

    return IterableZip([
          statesWithMoves,
          bishopGame.moveHistorySan,
          bishopGame.moveHistoryAlgebraic,
        ])
        .mapIndexed((index, parts) {
          final (state, moveSan, moveAlgebraic) = (
            cast<bishop.BishopState>(parts[0]),
            cast<String>(parts[1]),
            cast<String>(parts[2]),
          );

          final move = state.move!;

          // A dropped piece comes from the hand, which is no square; and it
          // reads the way the server writes it, `P@e3`.
          return switch (move) {
            final bishop.DropMove drop => Move(
              number: state.fullMoves + state.moveNumber - 1,
              to: bishopGame.size.squareName(drop.to),
              san: serverDropSanOf(moveSan),
              uci: dropUciOf(bishopGame, drop),
            ),
            _ => Move(
              number: state.fullMoves + state.moveNumber - 1,
              from: bishopGame.size.squareName(move.from),
              to: bishopGame.size.squareName(move.to),
              san: moveSan,
              uci: moveAlgebraic,
            ),
          };
        })
        .toList()
        .lock;
  }
}
