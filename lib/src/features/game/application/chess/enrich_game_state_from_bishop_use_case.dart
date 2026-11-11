import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_drops_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class EnrichGameStateFromBishopUseCase {
  const EnrichGameStateFromBishopUseCase({
    required this._mapHistoryToMoves,
    required this._mapLegalMoves,
    required this._mapLegalDrops,
  });

  final MapBishopHistoryToMovesUseCase _mapHistoryToMoves;
  final MapBishopLegalMovesUseCase _mapLegalMoves;
  final MapBishopLegalDropsUseCase _mapLegalDrops;

  /// [knownTimes] is when each ply of this round was played, by ply number,
  /// as far as earlier frames said. The board rebuilds the move list from the
  /// position and knows no times; the frames do, a full one for every ply and
  /// a move frame for its own.
  GameState call({
    required GameState state,
    required bishop.Game bishopGame,
    Map<int, int> knownTimes = const {},
  }) {
    // One pass over the legal moves for both maps: every frame pays for it.
    final legal = legalMovesOf(bishopGame);
    final lastNumber =
        bishopGame.state.fullMoves + bishopGame.state.moveNumber - 1;

    final times = {
      ...knownTimes,
      for (final move in state.moves)
        if (move.number != null && move.playedAtMs != null)
          move.number!: move.playedAtMs!,
      lastNumber: ?state.lastMove?.playedAtMs,
    };

    return state.copyWith(
      capturedPieces: getCapturedPiecesFromBishop(bishopGame),
      checkmate: bishopGame.checkmate,
      fen: bishopGame.fen,
      history: _mapHistoryToMoves(
        bishopGame,
      ).map((move) => move.copyWith(playedAtMs: times[move.number])).toIList(),
      inCheck: bishopGame.inCheck,
      lastMove: state.lastMove?.copyWith(number: lastNumber),
      legalMoves: _mapLegalMoves(bishopGame, legal),
      legalDrops: _mapLegalDrops(bishopGame, legal),
      pockets: pocketsOfBishop(bishopGame),
      fullMoves: bishopGame.state.fullMoves,
      halfMoves: bishopGame.state.halfMoves,
      stalemate: bishopGame.stalemate,
    );
  }
}
