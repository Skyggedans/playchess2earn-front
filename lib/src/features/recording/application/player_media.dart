import 'package:collection/collection.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/player_media.dart';

/// The facts a tile needs about [participant], or null while they are not in
/// the room.
///
/// The camera counts as on from the publisher's side — a camera publication
/// that is not muted — not from whether this viewer's subscription has a track
/// yet: a feed still subscribing is not a camera turned off.
PlayerMedia? playerMediaOf(Participant? participant) {
  if (participant == null) return null;

  final camera = _cameraOf(participant);

  return (
    isCameraOn: camera != null && !camera.muted,
    isMicOn: participant.audioTrackPublications.any(
      (publication) => !publication.muted,
    ),
    isSpeaking: participant.isSpeaking,
  );
}

/// The camera track to render for [participant], once subscribed and unmuted.
VideoTrack? cameraTrackOf(Participant? participant) {
  final track = participant == null ? null : _cameraOf(participant)?.track;

  return track is VideoTrack && !track.muted ? track : null;
}

TrackPublication? _cameraOf(Participant participant) => participant
    .videoTrackPublications
    .firstWhereOrNull((publication) => publication.source == .camera);
