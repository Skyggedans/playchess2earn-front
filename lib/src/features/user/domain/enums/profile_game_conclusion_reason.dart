/// How one round in a profile's history ended (EG-814), as the server recorded
/// it — the line under the mini board a row previews.
///
/// The user feature's own copy of the server's `GameConclusionReason`, because
/// the game feature's enum is private to it. Null on a row for a round that
/// ended before the server kept a reason, and for any value newer than this
/// client: the row then says nothing about how it ended rather than guessing.
enum ProfileGameConclusionReason {
  checkmate,
  resignation,
  timeout,
  disconnect,
  agreement,
  stalemate,
  fiftyMove,
  insufficientMaterial,
  aborted,
  noFirstMove,
  timeoutInsufficientMaterial,
  captureLost,
}
