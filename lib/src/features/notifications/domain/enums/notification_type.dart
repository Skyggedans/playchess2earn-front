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
  tournamentGameReady,
  tournamentPrizeWon,
  autoWithdrawalFiled,
  autoWithdrawalApproved,
  autoWithdrawalPaused,
  unknown,
}
