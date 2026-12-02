/// The STOMP destinations the tournament feature subscribes to.
///
/// These live behind functions rather than inline in the providers because the
/// interpolation was once escaped (`'/topic/user/\$userId/tournament'`), which
/// subscribed every client to a literal, non-existent topic. The arena one was
/// merely dead; the per-user one is matched by `ownUserDestination()` server
/// side, so it was *denied* — and a denied SUBSCRIBE closes the whole STOMP
/// connection, taking notifications, running games and presence down with it.
/// A string that can fail that way belongs somewhere a test can read it.
abstract final class TournamentTopics {
  /// The public arena scoreboard. Watchable by a guest.
  static String arena(String tournamentId) => '/topic/tournament/$tournamentId';

  /// What the people watching an arena are reacting with. Under the arena
  /// topic's own subscribe rule, so a guest may follow it too.
  static String reactions(String tournamentId) =>
      '/topic/tournament/$tournamentId/reactions';

  /// The crowd's "who wins?" counts, one board per frame. Under the arena
  /// topic's subscribe rule like the reactions, so a guest may follow it too.
  static String votes(String tournamentId) =>
      '/topic/tournament/$tournamentId/votes';

  /// The signed-in player's own arena channel — pairing, rank, payout. Guarded
  /// server-side so only its owner may subscribe.
  static String user(int userId) => '/topic/user/$userId/tournament';
}
