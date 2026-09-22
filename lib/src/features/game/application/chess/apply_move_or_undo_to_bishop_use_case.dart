import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/board_fen.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';

class ApplyMoveOrUndoToBishopUseCase {
  const ApplyMoveOrUndoToBishopUseCase();

  void call({
    required bishop.Game bishopGame,
    required GameState incoming,
    required GameState previous,
  }) {
    if (incoming.status == .moveReverted &&
        previous.lastMove != null &&
        previous.lastMove!.uci != incoming.lastMove?.uci &&
        bishopGame.canUndo) {
      bishopGame.undo();

      return;
    }

    // A full frame (the snapshot on SUBSCRIBE, a rematch frame) names every ply
    // of the round; when it holds more than the board does — a reconnect that
    // missed a move — the last move alone could not say what was missed.
    if (incoming.moves.length >= bishopGame.history.length) {
      sync(bishopGame, incoming.moves);

      return;
    }

    final lastMove = incoming.lastMove;

    if (lastMove == null) return;

    // Every frame carries the last move, not only the one that made it: the
    // evaluation that follows each move, the terminal frame, a rematch offer,
    // the snapshot on each SUBSCRIBE. Bishop resolves a SAN against the side to
    // move, so replaying one the board already holds plays a phantom move
    // whenever the same SAN is legal for the other side (a recapture, O-O) —
    // which is how 18…Qxf3+ became 19.Qxf3 and left white without a move.
    if (!_isUnseen(bishopGame, lastMove, previous)) return;

    loadMove(bishopGame, lastMove);
  }

  /// Starts a fresh board from the position the round started from.
  ///
  /// A board built from the variant alone starts where the variant says —
  /// which for Chess960 is a back rank of its own, drawn by bishop, while the
  /// one the round is played on was drawn by the server. A snapshot names the
  /// start (`sf`) whatever ply it is at, and the move list is replayed on it;
  /// a frame from an older server names none, and then only a round's first
  /// frame can say — its position is the start. Only a board that holds no
  /// move yet takes either.
  void seed(bishop.Game bishopGame, GameState frame) {
    final isRoundStart = frame.lastMove == null && frame.moves.isEmpty;
    final fen = frame.startFen ?? (isRoundStart ? frame.fen : null);

    if (fen == null) return;

    if (bishopGame.history.length != 1) return;

    if (boardOf(bishopGame.fen) == boardOf(fen)) return;

    // `setup` appends the position to the history rather than replacing it.
    bishopGame.history.clear();
    bishopGame.setup(fen: fen);
  }

  /// Brings [bishopGame] level with [moves]: plays the plies the board does
  /// not hold yet, and nothing when it already holds them all.
  void sync(bishop.Game bishopGame, Iterable<Move> moves) {
    moves.skip(bishopGame.history.length - 1).forEach((move) {
      loadMove(bishopGame, move);
    });
  }

  /// Plays [move] as the server wrote it: by SAN, and by UCI when bishop
  /// does not resolve the SAN — scalachess and bishop disambiguate three
  /// candidates differently, and a UCI names the squares outright.
  ///
  /// A move bishop holds illegal is played all the same, found among the
  /// moves it would generate without the legality filter: the server ruled
  /// on legality when it accepted the move, and its rules are not always
  /// bishop's — atomic lets kings touch and lets a capture explode the
  /// other king out of check. A board that refuses the server's move is
  /// wrong from then on; one that plays it is right.
  void loadMove(bishop.Game bishopGame, Move move) {
    final san = move.san;
    final uci = move.uci ?? _uciOf(move);
    final algebraic = uci == null ? null : _algebraicForBishop(uci);

    final bishopMove =
        (san == null ? null : bishopGame.getMoveSan(_sanForBishop(san))) ??
        (algebraic == null ? null : bishopGame.getMove(algebraic)) ??
        (algebraic == null ? null : _pseudoLegalMove(bishopGame, algebraic));

    if (bishopMove != null) {
      bishopGame.makeMove(bishopMove);
    }
  }

  bishop.Move? _pseudoLegalMove(bishop.Game bishopGame, String algebraic) {
    final moves = bishopGame
        .generatePlayerMoves(bishopGame.turn, _unfiltered)
        .where((m) => bishopGame.toAlgebraic(m) == algebraic);

    return moves.isEmpty ? null : moves.first;
  }

  static const _unfiltered = bishop.MoveGenParams(
    captures: true,
    quiet: true,
    castling: true,
    legal: false,
  );

  String? _uciOf(Move move) {
    final (from, to) = (move.from, move.to);

    return from == null || to == null ? null : '$from$to'.toLowerCase();
  }

  /// The server writes a pawn drop with its letter (`P@e4`), bishop without.
  String _sanForBishop(String san) =>
      san.startsWith('P@') ? san.substring(1) : san;

  /// The server writes a drop's UCI as `N@e4`, bishop's algebraic is `n@e4`.
  String _algebraicForBishop(String uci) =>
      uci.contains('@') ? uci.toLowerCase() : uci;

  /// Whether [move] is the ply the board is waiting for. The server numbers
  /// plies from 1 within a round, and bishop's history starts with the initial
  /// position, so the next ply is `history.length`. A frame without a number
  /// falls back to comparing against the last move seen.
  bool _isUnseen(bishop.Game bishopGame, Move move, GameState previous) {
    final number = move.number;

    if (number != null) return number == bishopGame.history.length;

    return move.uci != previous.lastMove?.uci;
  }
}
