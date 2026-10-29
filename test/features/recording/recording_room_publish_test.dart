import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';

import '../../support/fake_capture.dart';

/// A publication nobody here reads: the room only needs one handed back.
class _FakePublication<T extends LocalTrack>
    implements LocalTrackPublication<T> {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// The player's side of the room: records what was published and what was
/// opened, in order. Anything else is a miswiring.
class _FakeParticipant implements LocalParticipant {
  _FakeParticipant({this._failing});

  /// A held track whose publish the SFU refuses.
  final LocalTrack? _failing;

  final List<LocalTrack> published = [];
  final List<TrackSource> opened = [];

  @override
  Future<LocalTrackPublication<LocalVideoTrack>> publishVideoTrack(
    LocalVideoTrack track, {
    VideoPublishOptions? publishOptions,
  }) async {
    if (identical(track, _failing)) throw Exception('publish refused');

    published.add(track);

    return _FakePublication<LocalVideoTrack>();
  }

  @override
  Future<LocalTrackPublication<LocalAudioTrack>> publishAudioTrack(
    LocalAudioTrack track, {
    AudioPublishOptions? publishOptions,
  }) async {
    if (identical(track, _failing)) throw Exception('publish refused');

    published.add(track);

    return _FakePublication<LocalAudioTrack>();
  }

  @override
  Future<LocalTrackPublication?> setCameraEnabled(
    bool enabled, {
    CameraCaptureOptions? cameraCaptureOptions,
  }) async {
    if (enabled) opened.add(.camera);

    return null;
  }

  @override
  Future<LocalTrackPublication?> setMicrophoneEnabled(
    bool enabled, {
    AudioCaptureOptions? audioCaptureOptions,
  }) async {
    if (enabled) opened.add(.microphone);

    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// Whether [track] was handed back to the browser.
bool _isStopped(LocalTrack track) => FakeCaptureDevices().isStopped(track);

void main() {
  test(
    'the tracks granted in the click are published, the screen included',
    () async {
      final camera = fakeVideoTrack(.camera);
      final microphone = fakeAudioTrack();
      final screen = fakeVideoTrack(.screenShareVideo);
      final participant = _FakeParticipant();

      final error = await publishPlayerMedia(
        participant,
        CaptureGrant(camera: camera, microphone: microphone, screen: screen),
      );

      expect(error, isNull);
      expect(participant.published, [camera, microphone, screen]);
      expect(participant.opened, isEmpty);
    },
  );

  test('a grant without a screen publishes camera and microphone', () async {
    final camera = fakeVideoTrack(.camera);
    final microphone = fakeAudioTrack();
    final participant = _FakeParticipant();

    final error = await publishPlayerMedia(
      participant,
      CaptureGrant(camera: camera, microphone: microphone),
    );

    expect(error, isNull);
    expect(participant.published, [camera, microphone]);
    expect(participant.opened, isEmpty);
  });

  test('without a held grant the devices are opened as before', () async {
    final participant = _FakeParticipant();

    final error = await publishPlayerMedia(participant, null);

    expect(error, isNull);
    expect(participant.published, isEmpty);
    expect(participant.opened, [TrackSource.camera, TrackSource.microphone]);
  });

  test(
    'a held track that fails to publish reads as stream unavailable',
    () async {
      final camera = fakeVideoTrack(.camera);
      final microphone = fakeAudioTrack();
      final screen = fakeVideoTrack(.screenShareVideo);
      final participant = _FakeParticipant(failing: camera);

      final error = await publishPlayerMedia(
        participant,
        CaptureGrant(camera: camera, microphone: microphone, screen: screen),
      );

      expect(error, RecordingRoomError.streamUnavailable);
      expect(participant.published, [microphone, screen]);
      expect(participant.opened, isEmpty);

      // Nobody owns a track the room did not take, so its device is let go
      // rather than left capturing.
      expect(_isStopped(camera), isTrue);
      expect([microphone, screen].where(_isStopped), isEmpty);
    },
  );

  test(
    'a screen-only grant publishes the screen and opens the camera and microphone',
    () async {
      final screen = fakeVideoTrack(.screenShareVideo);
      final participant = _FakeParticipant();

      final error = await publishPlayerMedia(
        participant,
        CaptureGrant(screen: screen, seat: const .waiting('g1')),
      );

      expect(error, isNull);
      expect(participant.published, [screen]);
      expect(participant.opened, [TrackSource.camera, TrackSource.microphone]);
    },
  );
}
