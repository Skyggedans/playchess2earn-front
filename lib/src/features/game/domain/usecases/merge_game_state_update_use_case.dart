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
      // Same rule for what the game settled for — the amounts arrive with the
      // result and must survive every frame after it, or the payout breakdown
      // disappears from the result card.
      stakeAmount: incoming.stakeAmount ?? previous.stakeAmount,
      rakeAmount: incoming.rakeAmount ?? previous.rakeAmount,
      isSettled: incoming.isSettled ?? previous.isSettled,
      // The ending obeys the same rule: it arrives on the finishing frame, and a
      // later one that omits it (a rematch offer, say) must not blank the line
      // the result card explains the result with.
      conclusionReason: incoming.conclusionReason ?? previous.conclusionReason,
      concludedBy: incoming.concludedBy ?? previous.concludedBy,
      // Configuration the frame carries: keep the last value rather than let a
      // frame that omits it blank the countdown and the prospective payout.
      disconnectGrace: incoming.disconnectGrace ?? previous.disconnectGrace,
      settlementRakeBps:
          incoming.settlementRakeBps ?? previous.settlementRakeBps,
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
