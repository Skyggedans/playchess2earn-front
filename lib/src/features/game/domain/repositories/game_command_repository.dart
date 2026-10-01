import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The board's commands.
///
/// Each names the [round] it was sent in, and an answer to an offer — an
/// accept or a decline — the [offerId] it answers, both as the last frame
/// named them. The server refuses a command for a round the board has left,
/// and an answer naming another offer than the one standing: that is how a
/// late copy is told from a fresh command once the board has come back round
/// to where the command is valid again. Null sends none — not checked.
abstract interface class GameCommandRepository {
  void abort({int? round});

  /// Settles a win by abandonment now, rather than waiting for the server's
  /// own sweep to reach this game.
  Future<void> claimForfeit();

  void acceptDraw({String? offerId, int? round});

  void acceptRematch({String? offerId, int? round});

  void acceptRevertMove({String? offerId, int? round});

  void declineDraw({String? offerId, int? round});

  void declineRematch({String? offerId, int? round});

  void declineRevertMove({String? offerId, int? round});

  /// [number] is the ply this move is, counted from the last frame; the
  /// server refuses a move naming another ply, which is how a frame
  /// delivered twice is told from a move. Null sends none — not checked.
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    int? number,
    int? round,
  });

  /// A crazyhouse drop: a [role] from the hand onto [square], sent the way
  /// the server reads it — `P@e3` in the UCI, [square] in `t`, and no square
  /// to come from. [number] as for [move].
  void drop(PieceRole role, String square, {int? number, int? round});

  void offerDraw({int? round});

  void offerRematch({int? round});

  void offerRevertMove({int? round});

  void resign({int? round});

  /// Hand the opponent extra time on their clock.
  void addTime({int? round});

  void sendMove(Move move);
}
