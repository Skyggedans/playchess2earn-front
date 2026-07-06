import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class MergeGameStateUpdateUseCase {
  const MergeGameStateUpdateUseCase();

  GameState call({required GameState previous, required GameState incoming}) {
    var merged = previous.copyWith(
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
      winnerSide: incoming.winnerSide,
      // Settled only on the finishing frame; keep the last known value so a
      // later non-settling frame (e.g. a rematch offer) can't wipe it.
      whiteRatingDelta: incoming.whiteRatingDelta ?? previous.whiteRatingDelta,
      blackRatingDelta: incoming.blackRatingDelta ?? previous.blackRatingDelta,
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
