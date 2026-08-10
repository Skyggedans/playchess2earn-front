/// Where a player stands in the pre-game flow — one value per screen in the
/// mockup, plus [idle] for "not searching".
enum MatchmakingPhase {
  idle,

  /// Queued, waiting for the engine to find someone. Nothing is escrowed yet.
  searching,

  /// An opponent was found and the offer is on the table, counting down.
  proposed,

  /// You confirmed and your stake is held; the opponent has not confirmed yet.
  awaitingOpponent,

  /// Both confirmed — the game exists and the client should open it.
  matched,

  /// A phase this build predates. Treated as [idle] rather than rendered blank.
  unknown;

  /// Whether the player is somewhere in the flow, i.e. the screen has something
  /// to show and leaving it means cancelling something.
  bool get isActive => this != idle && this != unknown;

  /// Whether an offer is on the table, in either direction.
  bool get hasPairing => this == proposed || this == awaitingOpponent;
}
