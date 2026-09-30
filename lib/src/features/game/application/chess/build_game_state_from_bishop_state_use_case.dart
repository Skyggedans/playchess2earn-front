import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/core/chess/extensions.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';

class BuildGameStateFromBishopStateUseCase {
  const BuildGameStateFromBishopStateUseCase();

  GameState call({
    required GameState base,
    required bishop.BishopState bishopState,
    required bishop.Game bishopGame,
  }) {
    return GameState(
      id: base.id,
      capturedPieces: getCapturedPiecesFromBishop(bishopGame, bishopState),
      pockets: pocketsOfBishop(bishopGame, bishopState),
      currentSide: mapBishopColourToGameSide(bishopState.turn),
      evaluation: base.evaluation,
      fen: bishopState.fen(bishopGame),
      fullMoves: bishopState.fullMoves,
      halfMoves: bishopState.halfMoves,
      inCheck: bishopState.meta?.inCheck[bishopState.turn] ?? false,
      lastMove: switch (bishopState.move) {
        null => null,
        // A drop comes from the hand, which is no square.
        final bishop.DropMove drop => Move(
          number: bishopState.fullMoves + bishopState.moveNumber - 1,
          to: bishopGame.size.squareName(drop.to),
          uci: dropUciOf(bishopGame, drop),
        ),
        final move => Move(
          number: bishopState.fullMoves + bishopState.moveNumber - 1,
          from: bishopGame.size.squareName(move.from),
          to: bishopGame.size.squareName(move.to),
        ),
      },
      lobbyGame: base.lobbyGame,
      ownSide: base.ownSide,
      receivedAt: DateTime.now(),
    );
  }
}
