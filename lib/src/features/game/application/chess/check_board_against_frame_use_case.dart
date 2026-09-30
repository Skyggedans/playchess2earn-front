import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/board_fen.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

/// A frame the client's board disagreed with, and what was done about it.
class BoardDesync {
  const BoardDesync({
    required this.isFullFrame,
    required this.round,
    required this.ply,
    required this.clientFen,
    required this.serverFen,
    required this.isRepaired,
  });

  final bool isFullFrame;
  final int round;
  final int? ply;

  /// The board before any repair — the evidence.
  final String clientFen;
  final String serverFen;

  /// Whether undoing back to the frame and replaying brought the board level;
  /// when not, only a fresh snapshot can.
  final bool isRepaired;

  /// The report's headline is its first line, and the fingerprint is built
  /// from that line alone — a word with a digit, or eight hex letters, in it
  /// collapses to `#`, but a FEN's `pppppppp` would not, and every position
  /// would count as a defect of its own. So the facts go on the second line.
  String get message =>
      'board desync after ${isFullFrame ? 'full' : 'short'} frame, '
      '${isRepaired ? 'repaired' : 'snapshot requested'}\n'
      'round $round ply $ply client $clientFen server $serverFen';
}

/// Holds the client's board to the server's `f` after every frame.
///
/// The board is built from the frames' moves, not from `f`, so a frame
/// misread — a SAN replayed for the wrong side, a dropped frame, a notation
/// the client does not resolve — leaves it silently wrong, and the player is
/// the one who finds out. This is the check the 9je9uqI5 incident lacked.
///
/// The repair is an undo, not a replay forward: the board that disagrees
/// most often holds a ply the server never sent, and playing more on top of
/// it repairs nothing. Undo to the frame's previous ply, replay the frame's
/// move, compare again; a full frame is replayed from the start. What still
/// disagrees after that is left for a snapshot from the server.
class CheckBoardAgainstFrameUseCase {
  const CheckBoardAgainstFrameUseCase({required this._applyMoveOrUndo});

  final ApplyMoveOrUndoToBishopUseCase _applyMoveOrUndo;

  /// The disagreement, after the repair; null when the board matches the
  /// frame, or when the frame carries no board to match.
  BoardDesync? call({
    required bishop.Game bishopGame,
    required GameState incoming,
  }) {
    final serverFen = incoming.fen;

    if (serverFen == null) return null;

    final clientFen = bishopGame.fen;

    if (_agrees(bishopGame, serverFen)) return null;

    final isFullFrame = incoming.moves.isNotEmpty || incoming.lastMove == null;

    _repair(bishopGame, incoming, isFullFrame);

    return BoardDesync(
      isFullFrame: isFullFrame,
      round: incoming.currentRoundNumber,
      ply: incoming.lastMove?.number,
      clientFen: clientFen,
      serverFen: serverFen,
      isRepaired: _agrees(bishopGame, serverFen),
    );
  }

  /// The ranks and the side to move — and the hands, where the server's FEN
  /// has them: a crazyhouse board is the pieces on it and the pieces in hand,
  /// and a hand that lost or gained a piece plays drops the server refuses.
  bool _agrees(bishop.Game bishopGame, String serverFen) {
    if (boardOf(bishopGame.fen) != boardOf(serverFen)) return false;

    final serverPockets = pocketsOfFen(serverFen);

    return serverPockets == null ||
        serverPockets == pocketsOfBishop(bishopGame);
  }

  void _repair(bishop.Game bishopGame, GameState incoming, bool isFullFrame) {
    if (isFullFrame) {
      _undoTo(bishopGame, 0);
      _applyMoveOrUndo.sync(bishopGame, incoming.moves);

      return;
    }

    final lastMove = incoming.lastMove;
    final ply = lastMove?.number;

    // A frame that does not say which ply it is cannot say where to undo to.
    if (lastMove == null || ply == null) return;

    _undoTo(bishopGame, ply - 1);

    if (bishopGame.history.length == ply) {
      _applyMoveOrUndo.loadMove(bishopGame, lastMove);
    }
  }

  /// Bishop's history starts with the initial position: [plies] moves on the
  /// board is a history of `plies + 1`.
  void _undoTo(bishop.Game bishopGame, int plies) {
    while (bishopGame.history.length > plies + 1 && bishopGame.canUndo) {
      bishopGame.undo();
    }
  }
}
