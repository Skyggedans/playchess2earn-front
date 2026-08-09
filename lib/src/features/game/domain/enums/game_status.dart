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
}
