import 'package:collection/collection.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';

/// The facts a tile needs about [participant], or null while they are not in
/// the room.
///
/// The camera and the screen count as on from the publisher's side — a
/// publication that is not muted — not from whether this viewer's
/// subscription has a track yet: a feed still subscribing is not a camera
/// turned off.
///
/// A camera the SFU will not let this viewer subscribe to is private: the
/// player holds it back from spectators (EG-639), so no track will come.
PlayerMedia? playerMediaOf(Participant? participant) {
  if (participant == null) return null;

  final camera = _cameraOf(participant);
  final screen = _screenOf(participant);

  return (
    isCameraOn: camera != null && !camera.muted,
    isMicOn: participant.audioTrackPublications.any(
      (publication) => !publication.muted,
    ),
    isSpeaking: participant.isSpeaking,
    isScreenOn: screen != null && !screen.muted,
    isPrivate: camera is RemoteTrackPublication && !camera.subscriptionAllowed,
  );
}

/// The camera track to render for [participant], once subscribed and unmuted.
VideoTrack? cameraTrackOf(Participant? participant) {
  final track = participant == null ? null : _cameraOf(participant)?.track;

  return track is VideoTrack && !track.muted ? track : null;
}

/// The screen-share track to render for [participant], once subscribed and
/// unmuted.
VideoTrack? screenTrackOf(Participant? participant) {
  final track = participant == null ? null : _screenOf(participant)?.track;

  return track is VideoTrack && !track.muted ? track : null;
}

TrackPublication? _cameraOf(Participant participant) => participant
    .videoTrackPublications
    .firstWhereOrNull((publication) => publication.source == .camera);

TrackPublication? _screenOf(Participant participant) => participant
    .videoTrackPublications
    .firstWhereOrNull((publication) => publication.source == .screenShareVideo);

/// What a Full game requires of a player and they are not publishing live: the
/// sources missing from the room, and the ones in it but muted.
typedef CaptureGaps = ({
  Set<CaptureSource> unpublished,
  Set<CaptureSource> muted,
});

/// What [participant] must publish live in a Full game and does not: camera and
/// microphone, and the screen when [isScreenCapable]. A source the browser ended
/// is unpublished (the SDK removes it); one muted is published but not live.
CaptureGaps captureGapsOf(
  LocalParticipant participant, {
  required bool isScreenCapable,
}) {
  final publications = {
    for (final source in CaptureSource.values)
      if (source != .screen || isScreenCapable)
        source: participant.getTrackPublicationBySource(trackSourceOf(source)),
  };

  return (
    unpublished: publications.keys
        .where((source) => publications[source] == null)
        .toSet(),
    muted: publications.keys
        .where((source) => publications[source]?.muted ?? false)
        .toSet(),
  );
}

/// The LiveKit source a Full game's [source] is published under.
TrackSource trackSourceOf(CaptureSource source) => switch (source) {
  .camera => .camera,
  .screen => .screenShareVideo,
  .microphone => .microphone,
};
