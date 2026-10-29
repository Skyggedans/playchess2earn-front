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
/// opened, in one log, in order. Anything else is a miswiring.
class _FakeParticipant implements LocalParticipant {
  _FakeParticipant({this._failing});

  /// A held track whose publish the SFU refuses.
  final LocalTrack? _failing;

  /// What the room brought on, in order: a [LocalTrack] is a held track it
  /// published, a [TrackSource] a device it opened. A publish the SFU refused
  /// brought nothing on and is not in it.
  final List<Object> calls = [];

  @override
  Future<LocalTrackPublication<LocalVideoTrack>> publishVideoTrack(
    LocalVideoTrack track, {
    VideoPublishOptions? publishOptions,
  }) async {
    if (identical(track, _failing)) throw Exception('publish refused');

    calls.add(track);

    return _FakePublication<LocalVideoTrack>();
  }

  @override
  Future<LocalTrackPublication<LocalAudioTrack>> publishAudioTrack(
    LocalAudioTrack track, {
    AudioPublishOptions? publishOptions,
  }) async {
    if (identical(track, _failing)) throw Exception('publish refused');

    calls.add(track);

    return _FakePublication<LocalAudioTrack>();
  }

  @override
  Future<LocalTrackPublication?> setCameraEnabled(
    bool enabled, {
    CameraCaptureOptions? cameraCaptureOptions,
  }) async {
    if (enabled) calls.add(TrackSource.camera);

    return null;
  }

  @override
  Future<LocalTrackPublication?> setMicrophoneEnabled(
    bool enabled, {
    AudioCaptureOptions? audioCaptureOptions,
  }) async {
    if (enabled) calls.add(TrackSource.microphone);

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
    'the tracks granted in the click are published, the screen first',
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
      expect(participant.calls, [screen, camera, microphone]);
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
    expect(participant.calls, [camera, microphone]);
  });

  test('without a held grant the devices are opened as before', () async {
    final participant = _FakeParticipant();

    final error = await publishPlayerMedia(participant, null);

    expect(error, isNull);
    expect(participant.calls, [TrackSource.camera, TrackSource.microphone]);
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
      expect(participant.calls, [screen, microphone]);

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

      // The screen goes on the air before a device is opened: the browser may
      // ask for the camera again, and a held screen waiting behind that prompt
      // is owned by nobody — the grant has let it go, the room has not taken
      // it — and cannot be asked for again without a click.
      expect(participant.calls, [
        screen,
        TrackSource.camera,
        TrackSource.microphone,
      ]);
    },
  );
}
