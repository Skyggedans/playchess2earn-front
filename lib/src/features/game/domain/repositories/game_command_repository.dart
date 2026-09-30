import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

abstract interface class GameCommandRepository {
  void abort();

  /// Settles a win by abandonment now, rather than waiting for the server's
  /// own sweep to reach this game.
  Future<void> claimForfeit();

  void acceptDraw();

  void acceptRematch();

  void acceptRevertMove();

  void declineDraw();

  void declineRematch();

  void declineRevertMove();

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
  });

  /// A crazyhouse drop: a [role] from the hand onto [square], sent the way
  /// the server reads it — `P@e3` in the UCI, [square] in `t`, and no square
  /// to come from. [number] as for [move].
  void drop(PieceRole role, String square, {int? number});

  void offerDraw();

  void offerRematch();

  void offerRevertMove();

  void resign();

  /// Hand the opponent extra time on their clock.
  void addTime();

  void sendMove(Move move);
}
