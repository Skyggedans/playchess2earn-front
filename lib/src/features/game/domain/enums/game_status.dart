enum GameStatus {
  aborted,
  drawn,
  drawOffered,
  finished,

  /// Lost by staying disconnected past the grace window — a decisive result,
  /// settled exactly like a loss on time.
  forfeited,
  inProgress,
  moveReverted,
  resigned,
  revertMoveOffered,
  started,
  timedOut,
  waitingForOpponent,
}

extension GameStatusX on GameStatus {
  /// Whether the game is under way: both players are at the board and the
  /// result is still open. Offers (draw, takeback) keep the game live.
  bool get isLive => switch (this) {
    .aborted ||
    .drawn ||
    .finished ||
    .forfeited ||
    .resigned ||
    .timedOut ||
    .waitingForOpponent => false,
    .drawOffered ||
    .inProgress ||
    .moveReverted ||
    .revertMoveOffered ||
    .started => true,
  };

  /// Whether the game reached an end — an outcome, or an abort.
  ///
  /// Not simply `!isLive`: a game waiting for an opponent is neither live nor
  /// over. Three copies of this set used to be maintained by hand (the page, the
  /// board and the result popup's dismissal), which is how the analysis board
  /// and the result card could disagree about whether a game was done.
  bool get isFinished => switch (this) {
    .aborted ||
    .drawn ||
    .finished ||
    .forfeited ||
    .resigned ||
    .timedOut => true,
    .drawOffered ||
    .inProgress ||
    .moveReverted ||
    .revertMoveOffered ||
    .started ||
    .waitingForOpponent => false,
  };
}
