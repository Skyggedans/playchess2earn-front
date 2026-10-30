/// What a player's LiveKit tracks say about them right now, as plain facts —
/// so a tile's state can be decided, and tested, without a room.
///
/// [isScreenOn] is a screen share published and not muted: a Full game's
/// third channel, on a device that can share one.
///
/// [isPrivate] is a player who keeps their video from spectators, as a
/// spectator sees them: their camera is published, and this viewer may not
/// subscribe to it. Never true for the opponent or for the viewer's own tile.
typedef PlayerMedia = ({
  bool isCameraOn,
  bool isMicOn,
  bool isSpeaking,
  bool isScreenOn,
  bool isPrivate,
});
