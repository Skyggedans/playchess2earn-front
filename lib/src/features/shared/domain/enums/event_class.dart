/// What kind of event a tournament is, in the words a player and a brand both
/// use: one that counts for rating, one that does not, or one for juniors.
///
/// Shared because the schedule, the tournament page and a brand's event rows
/// all say it, and they must say it the same way.
enum EventClass {
  casual,
  rated,

  /// For junior players: only brands carried for all ages sponsor it, and it
  /// can have no money missions.
  youth,

  /// A class this build predates, or a server that does not send one. Drawn as
  /// nothing rather than guessed at.
  unknown,
}
