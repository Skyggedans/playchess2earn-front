import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The board a player's own move leaves, and the move list to browse it by,
/// ahead of the server's answer.
typedef AnticipatedMove = ({GameState state, bishop.GameNavigator navigator});

/// Bishop's algebraic for a move from [from] to [to], promoting to
/// [promotion] when one was chosen.
String ownMoveAlgebraic(String from, String to, {Piece? promotion}) =>
    '$from$to${promotion?.symbol.toLowerCase() ?? ''}';

/// Bishop's algebraic for a drop of [role] from the hand onto [square].
String ownDropAlgebraic(PieceRole role, String square) =>
    '${_letterOf(role)}@$square';

/// Plays the player's own move on the board the server's frames built, reads
/// the position it leaves, and takes it back off.
///
/// The server's answer is a round trip away, and until it came the piece sat
/// where it was dropped with nothing else moving: no last-move squares, no
/// sound, the clocks still on the mover (EG-798). The move is put back
/// before returning — the board stays the server's, which is what every
/// frame is checked and replayed against.
class AnticipateOwnMoveUseCase {
  const AnticipateOwnMoveUseCase({required this._enrich});

  final EnrichGameStateFromBishopUseCase _enrich;

  /// [algebraic] played on [bishopGame] over [base], at [now]; null when the
  /// position holds no such move, and then the board waits for the server.
  AnticipatedMove? call({
    required GameState base,
    required bishop.Game bishopGame,
    required String algebraic,
    required DateTime now,
  }) {
    final move = legalMovesOf(
      bishopGame,
    ).where((legal) => bishopGame.toAlgebraic(legal) == algebraic).firstOrNull;

    if (move == null) return null;

    final lastMove = switch (move) {
      final bishop.DropMove drop => Move(
        number: bishopGame.history.length,
        to: bishopGame.size.squareName(drop.to),
        uci: dropUciOf(bishopGame, drop),
      ),
      _ => Move(
        number: bishopGame.history.length,
        from: algebraic.substring(0, 2),
        to: algebraic.substring(2, 4),
        uci: algebraic,
      ),
    };

    final ahead = _clocksSwapped(
      base,
      now,
    ).copyWith(currentSide: base.currentSide?.opposite, lastMove: lastMove);

    final knownTimes = {
      for (final played in base.history)
        if (played.number != null && played.playedAtMs != null)
          played.number!: played.playedAtMs!,
    };

    bishopGame.makeMove(move);

    try {
      final state = _enrich(
        state: ahead,
        bishopGame: bishopGame,
        knownTimes: knownTimes,
      );

      return (
        state: state.copyWith(
          lastMove: state.lastMove?.copyWith(
            san: state.history.lastOrNull?.san,
          ),
        ),
        // Built while the move is on the board: a navigator keeps the
        // positions it was made from, not the board.
        navigator: bishop.GameNavigator(game: bishopGame, startAtEnd: true),
      );
    } finally {
      bishopGame.undo();
    }
  }

  /// [base] with the mover's clock stopped where it stood at [now] plus the
  /// increment, and the other side's running from [now].
  ///
  /// The server credits the increment to the clock the move stops, and only
  /// a running clock (EG-805): crediting it here too means its echo confirms
  /// the figure instead of jumping it up by the increment.
  GameState _clocksSwapped(GameState base, DateTime now) {
    // No clock runs until both sides have moved, as on the seat's plate.
    final isRunning = base.history.length >= 2;
    final spent = now.difference(base.timersUpdatedAt ?? base.receivedAt);

    // The frames carry the increment on the lobby record only.
    final increment = switch (base.lobbyGame) {
      Game(timeLimit: .limited, :final timeIncrement) => timeIncrement,
      _ => Duration.zero,
    };

    Duration left(Duration time) {
      final remaining = time - spent;

      return (remaining.isNegative ? Duration.zero : remaining) + increment;
    }

    final stopped = switch (base.currentSide) {
      .white when isRunning => base.copyWith(
        whitePlayerTime: left(base.whitePlayerTime),
      ),
      .black when isRunning => base.copyWith(
        blackPlayerTime: left(base.blackPlayerTime),
      ),
      _ => base,
    };

    return stopped.copyWith(timersUpdatedAt: now);
  }
}

String _letterOf(PieceRole role) => switch (role) {
  .pawn => 'p',
  .knight => 'n',
  .bishop => 'b',
  .rook => 'r',
  .queen => 'q',
  .king => 'k',
};
