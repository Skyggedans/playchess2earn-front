import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class MergeGameStateUpdateUseCase {
  const MergeGameStateUpdateUseCase();

  GameState call({required GameState previous, required GameState incoming}) {
    var merged = previous.copyWith(
      bets: incoming.bets,
      currentSide: incoming.currentSide,
      halfMoves: incoming.halfMoves,
      fullMoves: incoming.fullMoves,
      evaluation: incoming.evaluation ?? previous.evaluation,
      lastMove: incoming.lastMove,
      offerNickname: incoming.offerNickname,
      receivedAt: incoming.receivedAt,
      rematchOffered: incoming.rematchOffered,
      status: incoming.status,
      currentRoundNumber: incoming.currentRoundNumber,
      viewers: incoming.viewers,
      winnerSide: incoming.winnerSide,
    );

    if (previous.status == .waitingForOpponent &&
        incoming.status != .waitingForOpponent) {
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
