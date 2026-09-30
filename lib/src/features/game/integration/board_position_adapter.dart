import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';

/// Public adapter: a playable [GameState] for a single standalone position.
///
/// A live game gets its legal moves from the server over STOMP, but a position
/// that exists only on the client — a puzzle, a preview — has nobody to ask, and
/// [RawBoard] reads `legalMoves` rather than computing them. This runs the
/// position through bishop, the engine the game feature already uses, so no
/// other feature has to take a chess dependency of its own.
///
/// Consumers: puzzles (the solving board), landing (the solve demo).
///
/// [ownSide] defaults to whichever side the fen says is to move, which is what
/// makes a puzzle board orient itself and accept the solver's move.
GameState positionStateFromFen(String fen, {String? id}) {
  final game = bishop.Game(
    variant: bishop.Variant.standard(),
    fen: _withoutHands(fen),
  );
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

/// Public adapter: the position [fen] becomes once [uci] is played on it, as a
/// read-only [GameState] — or null when the move is not legal there.
///
/// The move is carried back as `lastMove` so the board highlights it: a solved
/// puzzle that re-renders the position *before* the winning move un-plays the
/// thing the solver just found.
///
/// Consumers: landing (the solve demo's solved board).
GameState? positionStateAfterUci(String fen, String uci) {
  final game = bishop.Game(variant: bishop.Variant.standard(), fen: fen);

  if (!game.makeMoveString(uci)) return null;

  return GameState(
    receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
    fen: game.fen,
    lastMove: Move(
      from: uci.substring(0, 2),
      to: uci.substring(2, 4),
      uci: uci,
    ),
    inCheck: game.inCheck,
    isSpectator: true,
  );
}

/// [fen] with a crazyhouse board's hands and promotion marks taken out — the
/// board a standard game can read. Anything else comes back as it was.
String _withoutHands(String fen) {
  final fields = fen.trim().split(' ');
  final board = fields.first
      .split('/')
      .take(8)
      .join('/')
      .replaceAll(RegExp(r'\[[^\]]*\]'), '')
      .replaceAll('~', '');

  return [board, ...fields.skip(1)].join(' ');
}
