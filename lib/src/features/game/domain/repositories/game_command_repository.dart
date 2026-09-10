import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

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

  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    bool? isDrop,
  });

  void offerDraw();

  void offerRematch();

  void offerRevertMove();

  void resign();

  /// Hand the opponent extra time on their clock.
  void addTime();

  void sendMove(Move move);
}
