import 'package:bishop/bishop.dart' as bishop;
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

  GameState call({required GameState state, required bishop.Game bishopGame}) {
    // One pass over the legal moves for both maps: every frame pays for it.
    final legal = legalMovesOf(bishopGame);

    return state.copyWith(
      capturedPieces: getCapturedPiecesFromBishop(bishopGame),
      checkmate: bishopGame.checkmate,
      fen: bishopGame.fen,
      history: _mapHistoryToMoves(bishopGame),
      inCheck: bishopGame.inCheck,
      lastMove: state.lastMove?.copyWith(
        number: bishopGame.state.fullMoves + bishopGame.state.moveNumber - 1,
      ),
      legalMoves: _mapLegalMoves(bishopGame, legal),
      legalDrops: _mapLegalDrops(bishopGame, legal),
      pockets: pocketsOfBishop(bishopGame),
      fullMoves: bishopGame.state.fullMoves,
      halfMoves: bishopGame.state.halfMoves,
      stalemate: bishopGame.stalemate,
    );
  }
}
