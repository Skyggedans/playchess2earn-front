import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class EnrichGameStateFromBishopUseCase {
  const EnrichGameStateFromBishopUseCase({
    required MapBishopHistoryToMovesUseCase mapHistoryToMoves,
    required MapBishopLegalMovesUseCase mapLegalMoves,
  }) : _mapHistoryToMoves = mapHistoryToMoves,
       _mapLegalMoves = mapLegalMoves;

  final MapBishopHistoryToMovesUseCase _mapHistoryToMoves;
  final MapBishopLegalMovesUseCase _mapLegalMoves;

  GameState call({required GameState state, required bishop.Game bishopGame}) {
    return state.copyWith(
      capturedPieces: getCapturedPiecesFromBishop(bishopGame.state),
      checkmate: bishopGame.checkmate,
      fen: bishopGame.fen,
      history: _mapHistoryToMoves(bishopGame),
      inCheck: bishopGame.inCheck,
      lastMove: state.lastMove?.copyWith(
        number: bishopGame.state.fullMoves + bishopGame.state.moveNumber - 1,
      ),
      legalMoves: _mapLegalMoves(bishopGame),
      fullMoves: bishopGame.state.fullMoves,
      halfMoves: bishopGame.state.halfMoves,
      stalemate: bishopGame.stalemate,
    );
  }
}
