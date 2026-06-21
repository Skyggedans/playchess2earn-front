import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

abstract interface class GameCommandRepository {
  void abort();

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

  void sendMove(Move move);
}
