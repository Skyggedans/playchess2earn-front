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
/// own.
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
}
