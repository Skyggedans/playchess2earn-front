/// [unknown] is client-only, mirroring the data layer's `UNKNOWN` fallback: it
/// stands in for a wire type this build doesn't recognise, never for a real one.
enum NotificationType {
  inviteToGame,
  gameAccepted,
  gameDeclined,
  friendshipRequested,
  friendshipAccepted,
  friendshipRemoved,
  friendshipDeclined,
  followed,
  tribunalVerdict,
  tribunalCaseOpened,
  tribunalAppealDecided,
  fairPlayRefundPaid,

  /// The verdict against the opponent who cheated this player was overturned
  /// on appeal. Their refund stands.
  fairPlayVerdictOverturned,
  tournamentGameReady,
  tournamentPrizeWon,
  autoWithdrawalFiled,
  autoWithdrawalApproved,
  autoWithdrawalPaused,
  yourMove,
  tournamentStarting,
  gameStakeWon,
  gameStakeLost,
  depositCredited,
  responsibleLimitRaised,
  responsibleBreakEnded,
  sponsorInvite,
  sponsorshipSettled,
  directMessage,
  kycApproved,
  kycRejected,

  /// Somebody's boost pushed the viewer's own boosted game down the waiting
  /// list — the one notification the boost panel promises before it takes the
  /// money for the bid (EG-372).
  lobbyGameOutbid,

  /// A paid puzzle payout cleared its fair-play review and is on the balance
  /// (EG-824).
  puzzlePayoutCredited,

  /// A paid puzzle payout was refused after its fair-play review; the case is
  /// in the Tribunal.
  puzzlePayoutRefused,
  unknown,
}
