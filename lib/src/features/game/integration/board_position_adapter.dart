import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

/// Public adapter: a playable [GameState] for a single standalone position.
///
/// A live game gets its legal moves from the server over STOMP, but a position
/// that exists only on the client — a puzzle, a preview — has nobody to ask, and
/// [RawBoard] reads `legalMoves` rather than computing them. This runs the
/// position through bishop, the engine the game feature already uses, so no
/// other feature has to take a chess dependency of its own.
///
/// Consumers: puzzles (the solving board).
///
/// [ownSide] defaults to whichever side the fen says is to move, which is what
/// makes a puzzle board orient itself and accept the solver's move.
GameState positionStateFromFen(String fen, {String? id}) {
  final game = bishop.Game(variant: bishop.Variant.standard(), fen: fen);
  final side = mapBishopColourToGameSide(game.state.turn);

  return GameState(
    receivedAt: DateTime.now(),
    id: id,
    fen: game.fen,
    // Anything terminal makes RawBoard read-only, so a solvable position has to
    // present as a game in progress.
    status: .inProgress,
    ownSide: side,
    currentSide: side,
    legalMoves: const MapBishopLegalMovesUseCase().call(game),
    inCheck: game.inCheck,
    isSpectator: false,
  );
}
