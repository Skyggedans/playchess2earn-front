/// What somebody watching an arena may say without typing.
///
/// The names on the wire are the server's `TournamentReactionKind`.
enum ArenaReaction {
  fire('FIRE'),
  clap('CLAP'),
  wow('WOW'),
  gg('GG');

  const ArenaReaction(this.wire);

  final String wire;

  /// Null for a name this build does not know — a reaction a newer server
  /// added is skipped here, not drawn as something else.
  static ArenaReaction? tryParse(Object? wire) =>
      values.where((it) => it.wire == wire).firstOrNull;
}

/// One reaction arriving off the topic.
///
/// A plain object on purpose, with no equality of its own: two people sending
/// the same reaction a moment apart are two arrivals, and a value that compared
/// equal to the last one would be swallowed as "nothing changed".
class ArenaReactionArrival {
  ArenaReactionArrival(this.reaction);

  final ArenaReaction reaction;
}
