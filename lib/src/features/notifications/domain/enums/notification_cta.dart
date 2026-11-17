/// The button a row offers beside its headline (mockup `.nf-cta`).
///
/// The server decides which rows deserve one and sends the kind; the words are
/// this build's. The button follows the row's own link, so a kind never names
/// a destination. A kind this build has never heard of maps to no button at
/// all, never to a guessed one.
enum NotificationCta {
  /// "Make your move" — the board waiting on the reader.
  makeMove,

  /// "Play" — an arena board that is ready.
  playGame,

  /// "Go to lobby" — the tournament about to start.
  openTournament,
}
