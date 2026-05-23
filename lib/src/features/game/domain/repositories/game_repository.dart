import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

abstract interface class GameRepository {
  Future<Game> getById(String id);

  void abort();

  void acceptDraw();

  void acceptRematch();

  void acceptRevertMove();

  void declineDraw();

  void declineRematch();

  void declineRevertMove();

  void giveUp();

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

  void sendMove(Move move);

  Stream<GameState> watchState();
}
