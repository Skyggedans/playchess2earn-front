import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';

/// What a compact camera tile has to show for one player.
///
/// The tile used to know two things — a video track, or a spinner — so a
/// camera turned off, a room still joining and a room that refused us all read
/// as the same endless spinner.
enum MiniTileState {
  /// The room is joining, or the player is not in it yet.
  connecting,

  /// The player's camera is on.
  live,

  /// The player is in the room with no camera on — turned off, denied or
  /// covered; from here those look the same.
  cameraOff,

  /// This viewer hid the feeds on their own screen.
  hiddenByMe,

  /// The player keeps their video from spectators, and this viewer is one: the
  /// camera is on, and no feed will ever arrive here.
  keptPrivate,

  /// The room could not be joined at all (no LiveKit, permissions refused).
  unavailable,
}

/// Decides the tile from plain facts, in order of what a viewer most needs to
/// know: their own Hide first, then a player who keeps their video private,
/// then a working camera, then why there is none.
MiniTileState miniTileStateOf({
  required bool isHidden,
  required bool isConnecting,
  required bool hasError,
  PlayerMedia? media,
}) {
  if (isHidden) return .hiddenByMe;

  // Before live: a private camera is on, it is only not ours to watch.
  if (media?.isPrivate ?? false) return .keptPrivate;

  // A camera that is on wins over an error: the error is about this viewer's
  // own devices, and the opponent's feed can be perfectly fine.
  if (media?.isCameraOn ?? false) return .live;

  if (media != null && !isConnecting) return .cameraOff;

  if (hasError) return .unavailable;

  return .connecting;
}
