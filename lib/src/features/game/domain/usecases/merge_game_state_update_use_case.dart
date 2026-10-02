import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class MergeGameStateUpdateUseCase {
  const MergeGameStateUpdateUseCase();

  GameState call({required GameState previous, required GameState incoming}) {
    // A rematch round is a new board on the same id. What the last round
    // settled for, and how it ended, is the result card's business — not the
    // next round's, whose frames say nothing about either. Carrying them over
    // put "Draw by agreement" under round 2's moves and a payout on its card.
    final isNewRound =
        incoming.currentRoundNumber != previous.currentRoundNumber;

    final previousRound = isNewRound
        ? previous.copyWith(
            conclusionReason: null,
            concludedBy: null,
            stakeAmount: null,
            rakeAmount: null,
            isSettled: null,
            whiteRatingDelta: null,
            blackRatingDelta: null,
            // A new round starts somewhere of its own.
            startFen: null,
            // And with its own first moves to make.
            firstMoveDueAt: null,
          )
        : previous;

    var merged = previousRound.copyWith(
      currentSide: incoming.currentSide,
      halfMoves: incoming.halfMoves,
      fullMoves: incoming.fullMoves,
      evaluation: incoming.evaluation ?? previousRound.evaluation,
      lastMove: incoming.lastMove,
      // Named on the snapshot; the frames that follow say nothing about it.
      startFen: incoming.startFen ?? previousRound.startFen,
      offerNickname: incoming.offerNickname,
      // Every frame names the offer standing, so one without an id says none
      // stands: the id follows the frame with the offer, never outliving it —
      // an answer that named a gone offer would be refused.
      offerId: incoming.offerId,
      receivedAt: incoming.receivedAt,
      rematchOffered: incoming.rematchOffered,
      // Every frame carries a status; one this build does not know arrives
      // as none and the last one stands.
      status: incoming.status ?? previousRound.status,
      currentRoundNumber: incoming.currentRoundNumber,
      winnerSide: incoming.winnerSide,
      // The series score rides on the frame that ends a round; a frame that
      // says nothing about it (an evaluation, an offer) keeps the last one.
      whitePlayerScore:
          incoming.whitePlayerScore ?? previousRound.whitePlayerScore,
      blackPlayerScore:
          incoming.blackPlayerScore ?? previousRound.blackPlayerScore,
      // Settled only on the finishing frame; keep the last known value so a
      // later non-settling frame (e.g. a rematch offer) can't wipe it.
      whiteRatingDelta:
          incoming.whiteRatingDelta ?? previousRound.whiteRatingDelta,
      blackRatingDelta:
          incoming.blackRatingDelta ?? previousRound.blackRatingDelta,
      // Same rule for what the game settled for — the amounts arrive with the
      // result and must survive every frame after it, or the payout breakdown
      // disappears from the result card.
      stakeAmount: incoming.stakeAmount ?? previousRound.stakeAmount,
      rakeAmount: incoming.rakeAmount ?? previousRound.rakeAmount,
      isSettled: incoming.isSettled ?? previousRound.isSettled,
      // The ending obeys the same rule: it arrives on the finishing frame, and a
      // later one that omits it (a rematch offer, say) must not blank the line
      // the result card explains the result with.
      conclusionReason:
          incoming.conclusionReason ?? previousRound.conclusionReason,
      concludedBy: incoming.concludedBy ?? previousRound.concludedBy,
      // Configuration the frame carries: keep the last value rather than let a
      // frame that omits it blank the countdown and the prospective payout.
      disconnectGrace:
          incoming.disconnectGrace ?? previousRound.disconnectGrace,
      settlementRakeBps:
          incoming.settlementRakeBps ?? previousRound.settlementRakeBps,
      // Named on every frame of a round awaiting a first move and absent once
      // both sides have moved; the board's ply count ends the countdown, so a
      // frame that omits the deadline does not wipe it.
      firstMoveDueAt: incoming.firstMoveDueAt ?? previousRound.firstMoveDueAt,
      firstMoveWindow:
          incoming.firstMoveWindow ?? previousRound.firstMoveWindow,
      // The seats ride on the full frames — the snapshot, a rematch offer,
      // the start of a round — and every rematch swaps them (EG-501): taken
      // whenever a frame names them, kept when it does not. A short frame
      // never does.
      whitePlayerNickname:
          incoming.whitePlayerNickname ?? previousRound.whitePlayerNickname,
      blackPlayerNickname:
          incoming.blackPlayerNickname ?? previousRound.blackPlayerNickname,
      lobbyGame: incoming.lobbyGame ?? previousRound.lobbyGame,
    );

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
