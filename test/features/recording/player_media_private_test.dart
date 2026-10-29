import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/application/player_media.dart';

/// A player's camera as a spectator's room holds it: on, and subscribable
/// only when the player let spectators in.
class _FakeCameraPublication extends Fake
    implements RemoteTrackPublication<RemoteVideoTrack> {
  _FakeCameraPublication({required this.subscriptionAllowed});

  @override
  final bool subscriptionAllowed;

  @override
  TrackSource get source => .camera;

  @override
  bool get muted => false;

  @override
  RemoteVideoTrack? get track => null;
}

/// A player in a spectator's room, with only their camera published.
class _FakeRemoteParticipant extends Fake implements RemoteParticipant {
  _FakeRemoteParticipant(this._camera);

  final _FakeCameraPublication _camera;

  @override
  List<RemoteTrackPublication<RemoteVideoTrack>> get videoTrackPublications => [
    _camera,
  ];

  @override
  List<RemoteTrackPublication<RemoteAudioTrack>> get audioTrackPublications =>
      const [];

  @override
  bool get isSpeaking => false;
}

void main() {
  test('a camera a spectator may not subscribe to reads as private', () {
    final media = playerMediaOf(
      _FakeRemoteParticipant(
        _FakeCameraPublication(subscriptionAllowed: false),
      ),
    );

    expect(media?.isPrivate, isTrue);
    // The player's camera is still on: they hold it back, they did not turn
    // it off.
    expect(media?.isCameraOn, isTrue);
  });

  test('a camera a spectator may subscribe to is not private', () {
    final media = playerMediaOf(
      _FakeRemoteParticipant(_FakeCameraPublication(subscriptionAllowed: true)),
    );

    expect(media?.isPrivate, isFalse);
  });
}
