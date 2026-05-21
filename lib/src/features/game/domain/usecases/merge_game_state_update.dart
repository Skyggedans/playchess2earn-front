import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

class MergeGameStateUpdateUseCase {
  const MergeGameStateUpdateUseCase();

  GameState call({
    required GameState previous,
    required GameState incoming,
  }) {
    var merged = previous.copyWith(
      bets: incoming.bets,
      currentSide: incoming.currentSide,
      halfMoves: incoming.halfMoves,
      fullMoves: incoming.fullMoves,
      lastMove: incoming.lastMove,
      offerNickname: incoming.offerNickname,
      receivedAt: incoming.receivedAt,
      rematchOffered: incoming.rematchOffered,
      status: incoming.status,
      viewers: incoming.viewers,
      winnerSide: incoming.winnerSide,
    );

    if (previous.status == GameStatus.waitingForOpponent &&
        incoming.status != GameStatus.waitingForOpponent) {
      merged = merged.copyWith(
        blackPlayerNickname: incoming.blackPlayerNickname,
        lobbyGame: incoming.lobbyGame,
        whitePlayerNickname: incoming.whitePlayerNickname,
      );
    }

    if (previous.blackPlayerTime != incoming.blackPlayerTime ||
        previous.whitePlayerTime != incoming.whitePlayerTime) {
      merged = merged.copyWith(
        blackPlayerTime: incoming.blackPlayerTime,
        whitePlayerTime: incoming.whitePlayerTime,
        timersUpdatedAt: DateTime.now(),
      );
    }

    return merged;
  }
}
