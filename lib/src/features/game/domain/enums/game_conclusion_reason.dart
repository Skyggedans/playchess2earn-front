/// How a game reached its end, as a rule rather than as a status.
///
/// [GameStatus] says what the game became; this says why. The two are not the
/// same question: `drawn` covers an agreement, a stalemate, the fifty-move rule
/// and a dead position, and `finished` covers only checkmate. Before the server
/// sent this, the result card re-derived the ending from the board and from
/// which side happened to win — a guess that could not tell an agreed draw from
/// a stalemate at all.
///
/// Pairs with `GameState.concludedBy`, which names *who* chose it: set for
/// [resignation] and [agreement], null for every reason a rule produced on its
/// own — except on a voided round ([noFirstMove], or [disconnect] before both
/// sides had moved), which has no winner to tell the players apart: there it
/// names the player whose absence voided it.
///
/// Null on games that ended before the server recorded this, and on rounds
/// replayed from history — the ending text falls back to reading the status.
enum GameConclusionReason {
  checkmate,
  resignation,
  timeout,

  /// Lost by staying offline past the disconnect grace window.
  disconnect,

  /// A draw offer that the other player accepted.
  agreement,
  stalemate,
  fiftyMove,

  /// Neither side has the material to mate — a dead position.
  insufficientMaterial,

  /// Cancelled before it could finish: by a player, or by the stale sweep.
  aborted,

  /// A side's first move of a timed round not made in time: the round is
  /// voided, or lost on an arena board.
  noFirstMove,

  /// The flag fell against a side that cannot mate by any series of legal
  /// moves (FIDE 6.9): a draw. Whose flag it was is the side to move on the
  /// board the round ended on — a move after the flag is never played.
  timeoutInsufficientMaterial,
}
