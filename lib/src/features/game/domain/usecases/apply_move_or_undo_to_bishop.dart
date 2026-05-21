import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

class ApplyMoveOrUndoToBishopUseCase {
  const ApplyMoveOrUndoToBishopUseCase();

  void call({
    required bishop.Game bishopGame,
    required GameState incoming,
    required GameState previous,
  }) {
    if (incoming.status == GameStatus.moveReverted &&
        previous.lastMove != null &&
        previous.lastMove!.uci != incoming.lastMove?.uci &&
        bishopGame.canUndo) {
      bishopGame.undo();

      return;
    }

    final lastMove = incoming.lastMove;

    if (lastMove != null) {
      loadMove(bishopGame, lastMove);
    }
  }

  void loadMove(bishop.Game bishopGame, Move move) {
    bishop.Move? bishopMove;

    if (move.san != null) {
      bishopMove = bishopGame.getMoveSan(move.san!);
    } else {
      bishopMove = bishopGame.getMove('${move.from}${move.to}'.toLowerCase());
    }

    if (bishopMove != null) {
      bishopGame.makeMove(bishopMove);
    }
  }
}
