/// A private line to the opponent's client, for what the server does not
/// carry: whether one player silenced the other on their own screen.
///
/// A port so the voice state can be tested without LiveKit; the adapter is a
/// reliable data message in the game's room, addressed to the opponent alone.
abstract interface class PeerSignalChannel {
  /// The opponent's word on whether they muted this player.
  Stream<bool> get mutedYou;

  /// The opponent joined the room — again, after a reconnect or a new round.
  Stream<void> get peerJoined;

  /// Tells the opponent whether this player muted them. A no-op while they are
  /// not in the room: [peerJoined] is the cue to say it again.
  Future<void> sendMutedYou({required bool isMuted});

  void dispose();
}
