import 'dart:async';
import 'dart:collection';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/features/recording/application/player_media.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/restore_capture_use_case.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_capture.dart';
import 'support/fake_local_participant.dart';

const _gameId = 'g1';

const _me = User(id: 7, nickname: 'player');

/// The room as the game page holds it: joined or not, with the player's side
/// of it. Nothing else of it is read here.
class _Room extends Fake implements Room {
  _Room({required this.connectionState, this.localParticipant});

  @override
  final livekit.ConnectionState connectionState;

  @override
  final LocalParticipant? localParticipant;
}

/// The game's room notifier over [_room], with none of its join: a restore
/// reads only the room it has.
class _HeldRoom extends RecordingRoom {
  _HeldRoom(this._room);

  final Room _room;

  @override
  RecordingRoomState build(String gameId) => RecordingRoomState(room: _room);
}

/// A LiveKit room that joins nothing: connected from its join on, with
/// [localParticipant] as the player's side of it and nobody else in it.
class _JoinableRoom extends Fake implements Room {
  _JoinableRoom(this.localParticipant);

  @override
  final LocalParticipant localParticipant;

  final EventsEmitter<RoomEvent> _events = EventsEmitter<RoomEvent>();

  bool _isJoined = false;

  @override
  livekit.ConnectionState get connectionState =>
      _isJoined ? .connected : .disconnected;

  @override
  UnmodifiableMapView<String, RemoteParticipant> get remoteParticipants =>
      UnmodifiableMapView({});

  @override
  Future<void> connect(
    String url,
    String token, {
    ConnectOptions? connectOptions,
    RoomOptions? roomOptions,
    FastConnectOptions? fastConnectOptions,
  }) async {
    _isJoined = true;
  }

  @override
  EventsListener<RoomEvent> createListener({bool synchronized = false}) =>
      EventsListener(_events, synchronized: synchronized);

  @override
  Future<void> disconnect() async {
    _isJoined = false;
  }

  @override
  Future<bool> dispose() async => true;
}

/// The game's room joining [_room] rather than a LiveKit server; the rest of
/// it — the join, the first publish, the restore — is the real one.
class _JoiningRoom extends RecordingRoom {
  _JoiningRoom(this._room);

  final Room _room;

  @override
  Room createRoom() => _room;
}

/// The token endpoint, minus the network.
class _Tokens implements RecordingRepository {
  @override
  Future<String> getRoomToken(String gameId) async => 'token';
}

/// The player's live publications of [sources]: what the room has on the air.
List<FakeLocalPublication> _live(Iterable<TrackSource> sources) =>
    sources.map(FakeLocalPublication.new).toList();

Future<CaptureRefusal?> _restore(
  FakeLocalParticipant participant,
  FakeCaptureDevices devices, {
  bool isScreenCapable = true,
}) => restorePlayerCapture(
  participant,
  RestoreCaptureUseCase(repository: devices),
  devices,
  isScreenCapable: isScreenCapable,
);

/// The game's room, as [notifier] makes it, in one app whose browser is
/// [devices] and whose player is signed in.
RecordingRoom _roomNotifier(
  FakeCaptureDevices devices,
  RecordingRoom Function() notifier,
) {
  final container = ProviderContainer(
    overrides: [
      captureDevicesRepositoryProvider.overrideWithValue(devices),
      currentUserProvider.overrideWith((ref) async => _me),
      isShownToSpectatorsByDefaultProvider.overrideWithValue(false),
      liveKitUrlProvider.overrideWithValue('wss://livekit.test'),
      getRecordingRoomTokenUseCaseProvider.overrideWithValue(
        GetRecordingRoomTokenUseCase(recordingRepository: _Tokens()),
      ),
      recordingRoomProvider(_gameId).overrideWith(notifier),
    ],
  );

  addTearDown(container.dispose);

  // Watched for the whole test, as the game page keeps it.
  container.listen(recordingRoomProvider(_gameId), (_, _) {});

  return container.read(recordingRoomProvider(_gameId).notifier);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a lost screen is asked for again and published', () async {
    final devices = FakeCaptureDevices();
    final participant = FakeLocalParticipant(
      publications: _live([.camera, .microphone]),
    );

    final refusal = await _restore(participant, devices);

    expect(devices.asked, [CaptureSource.screen]);
    expect(participant.calls, ['publishVideoTrack:screenShareVideo']);
    expect(refusal, isNull);
  });

  test('a lost screen and camera are asked for, the screen first', () async {
    final devices = FakeCaptureDevices();
    final participant = FakeLocalParticipant(
      publications: _live([.microphone]),
    );

    final refusal = await _restore(participant, devices);

    expect(devices.asked, [CaptureSource.screen, CaptureSource.camera]);
    expect(participant.calls, [
      'publishVideoTrack:screenShareVideo',
      'publishVideoTrack:camera',
    ]);
    expect(refusal, isNull);
  });

  test(
    'the screen is asked in the click, before anything is awaited',
    () async {
      final screenGate = Completer<void>();
      final devices = FakeCaptureDevices(screenGate: screenGate);

      // A muted microphone too: its unmute is awaited, and must not come
      // before the picker.
      final participant = FakeLocalParticipant(
        publications: [FakeLocalPublication(.microphone, isMuted: true)],
      );

      final restoring = _restore(participant, devices);

      // The picker needs the click's user activation, so it must be open before
      // the first await gives the event loop a turn.
      expect(devices.asked, [CaptureSource.screen]);

      screenGate.complete();

      expect(await restoring, isNull);
      expect(devices.asked, [CaptureSource.screen, CaptureSource.camera]);
      expect(participant.calls, [
        'unmute:microphone',
        'publishVideoTrack:screenShareVideo',
        'publishVideoTrack:camera',
      ]);
    },
  );

  test('a muted microphone is unmuted, not opened again', () async {
    final devices = FakeCaptureDevices();
    final microphone = FakeLocalPublication(.microphone, isMuted: true);
    final participant = FakeLocalParticipant(
      publications: [
        ..._live([.camera, .screenShareVideo]),
        microphone,
      ],
    );

    final refusal = await _restore(participant, devices);

    expect(devices.asked, isNot(contains(CaptureSource.microphone)));
    expect(microphone.unmuteCount, 1);
    expect(participant.calls, ['unmute:microphone']);
    expect(refusal, isNull);
  });

  test(
    'a muted microphone whose device will not come back is named, and the rest still published',
    () async {
      final devices = FakeCaptureDevices();
      final microphone = FakeLocalPublication(
        .microphone,
        isMuted: true,
        isUnmuteFailing: true,
      );

      final participant = FakeLocalParticipant(publications: [microphone]);

      final refusal = await _restore(participant, devices);

      // Unmuted, not opened again: the publication is there, its device is
      // what failed.
      expect(microphone.unmuteCount, 1);
      expect(devices.asked, [CaptureSource.screen, CaptureSource.camera]);
      expect(participant.calls, [
        'publishVideoTrack:screenShareVideo',
        'publishVideoTrack:camera',
      ]);
      expect(refusal, const CaptureRefusal(missing: {.microphone}));
    },
  );

  test(
    'a tab or a window is refused in its own words and nothing published',
    () async {
      final devices = FakeCaptureDevices(screen: .tabOrWindow);
      final participant = FakeLocalParticipant(
        publications: _live([.camera, .microphone]),
      );

      final refusal = await _restore(participant, devices);

      expect(
        refusal,
        const CaptureRefusal(isWrongSurface: true, missing: {.screen}),
      );
      expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isTrue);
      expect(participant.calls, isEmpty);
    },
  );

  test(
    'a screen that comes back is published even while the camera is refused',
    () async {
      final devices = FakeCaptureDevices(isCameraGranted: false);
      final participant = FakeLocalParticipant(
        publications: _live([.microphone]),
      );

      final refusal = await _restore(participant, devices);

      // Each source back is one gap fewer: the camera's refusal does not take
      // the screen down with it.
      expect(participant.calls, ['publishVideoTrack:screenShareVideo']);
      expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isFalse);
      expect(refusal?.missing, {CaptureSource.camera});
      expect(refusal?.isWrongSurface, isFalse);
    },
  );

  test(
    'a device that cannot share a screen is asked for camera and microphone only',
    () async {
      final devices = FakeCaptureDevices(isScreenCaptureSupported: false);
      final participant = FakeLocalParticipant();

      final refusal = await _restore(
        participant,
        devices,
        isScreenCapable: false,
      );

      expect(devices.asked, [CaptureSource.camera, CaptureSource.microphone]);
      expect(participant.calls, [
        'publishVideoTrack:camera',
        'publishAudioTrack',
      ]);
      expect(refusal, isNull);
    },
  );

  test('nothing missing asks for nothing', () async {
    final devices = FakeCaptureDevices();
    final participant = FakeLocalParticipant(
      publications: _live([.camera, .screenShareVideo, .microphone]),
    );

    final refusal = await _restore(participant, devices);

    expect(devices.asked, isEmpty);
    expect(participant.calls, isEmpty);
    expect(refusal, isNull);
  });

  test('a track that fails to publish is handed back and named', () async {
    final devices = FakeCaptureDevices();
    final participant = FakeLocalParticipant(
      publications: _live([.screenShareVideo, .microphone]),
    )..failPublishOf = .camera;

    final refusal = await _restore(participant, devices);

    // Nobody owns a track the room did not take, so its device is let go
    // rather than left capturing.
    expect(devices.isStopped(devices.opened[CaptureSource.camera]!), isTrue);
    expect(refusal?.missing, {CaptureSource.camera});
  });

  test(
    'a screen the browser ends while the camera is asked for is stopped and named rather than published, and the camera still goes on the air',
    () async {
      final devices = FakeCaptureDevices(isScreenEndedInPrompts: true);
      final participant = FakeLocalParticipant(
        publications: _live([.microphone]),
      );

      final refusal = await _restore(participant, devices);

      // Its one `ended` fired during the camera prompt, before the room could
      // listen for it: on the air it would read as live for the rest of the
      // game, and neither Share again nor the server would see it gone.
      expect(devices.asked, [CaptureSource.screen, CaptureSource.camera]);
      expect(participant.calls, ['publishVideoTrack:camera']);
      expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isTrue);
      expect(refusal, const CaptureRefusal(missing: {.screen}));
    },
  );

  test(
    'a screen the browser ends while a muted camera is unmuted is stopped and named rather than published',
    () async {
      final unmuteGate = Completer<void>();
      final devices = FakeCaptureDevices();
      final participant = FakeLocalParticipant(
        publications: [
          ..._live([.microphone]),
          FakeLocalPublication(.camera, isMuted: true, unmuteGate: unmuteGate),
        ],
      );

      final restoring = _restore(participant, devices);

      // The screen came back live, and the camera's unmute holds its publish
      // back while the player stops the share from the browser's bar.
      await pumpEventQueue();

      devices.endScreen();
      unmuteGate.complete();

      expect(await restoring, const CaptureRefusal(missing: {.screen}));
      expect(participant.calls, ['unmute:camera']);
      expect(devices.isStopped(devices.opened[CaptureSource.screen]!), isTrue);
    },
  );

  group('what a Full game misses', () {
    test('a source the browser ended is unpublished, a muted one muted', () {
      final participant = FakeLocalParticipant(
        publications: [
          ..._live([.microphone]),
          FakeLocalPublication(.camera, isMuted: true),
        ],
      );

      final gaps = captureGapsOf(participant, isScreenCapable: true);

      expect(gaps.unpublished, {CaptureSource.screen});
      expect(gaps.muted, {CaptureSource.camera});
    });

    test('a device that cannot share a screen does not miss one', () {
      final participant = FakeLocalParticipant(
        publications: _live([.camera, .microphone]),
      );

      final gaps = captureGapsOf(participant, isScreenCapable: false);

      expect(gaps.unpublished, isEmpty);
      expect(gaps.muted, isEmpty);
    });
  });

  group("the game's room", () {
    test('a room not joined asks for nothing, and says so', () async {
      final devices = FakeCaptureDevices();
      final participant = FakeLocalParticipant();

      final room = _roomNotifier(
        devices,
        () => _HeldRoom(
          _Room(connectionState: .reconnecting, localParticipant: participant),
        ),
      );

      expect(
        await room.restoreCapture(),
        const CaptureRestoreOutcome.notAsked(),
      );
      expect(devices.asked, isEmpty);
      expect(participant.calls, isEmpty);
    });

    test(
      'a room still on its first publish asks for nothing, and says so, so the camera and the microphone go on the air once',
      () async {
        final devices = FakeCaptureDevices();
        final cameraPrompt = Completer<void>();
        final participant = FakeLocalParticipant(cameraGate: cameraPrompt);
        final liveKit = _JoinableRoom(participant);
        final room = _roomNotifier(devices, () => _JoiningRoom(liveKit));
        final joining = room.connect(isSpectator: false);

        await pumpEventQueue();

        // Joined, with the first publish waiting on the camera prompt: only
        // that publish stands between this press and a second camera and
        // microphone on the air.
        expect(liveKit.connectionState, livekit.ConnectionState.connected);
        expect(participant.calls, [
          'setTrackSubscriptionPermissions',
          'setCameraEnabled:true',
        ]);

        expect(
          await room.restoreCapture(),
          const CaptureRestoreOutcome.notAsked(),
        );
        expect(devices.asked, isEmpty);
        expect(participant.calls, [
          'setTrackSubscriptionPermissions',
          'setCameraEnabled:true',
        ]);

        cameraPrompt.complete();
        await joining;

        // That publish brought the camera and the microphone; Share again now
        // asks for what it never carries without a grant, the screen alone.
        expect(
          await room.restoreCapture(),
          const CaptureRestoreOutcome.restored(),
        );
        expect(devices.asked, [CaptureSource.screen]);
        expect(participant.calls, [
          'setTrackSubscriptionPermissions',
          'setCameraEnabled:true',
          'setMicrophoneEnabled:true',
          'publishVideoTrack:screenShareVideo',
        ]);
      },
    );

    test(
      'a joined room restores what this browser can share, in the click',
      () async {
        final screenGate = Completer<void>();
        final devices = FakeCaptureDevices(screenGate: screenGate);
        final participant = FakeLocalParticipant(
          publications: _live([.camera, .microphone]),
        );

        final room = _roomNotifier(
          devices,
          () => _HeldRoom(
            _Room(connectionState: .connected, localParticipant: participant),
          ),
        );

        final restoring = room.restoreCapture();

        expect(devices.asked, [CaptureSource.screen]);

        screenGate.complete();

        expect(await restoring, const CaptureRestoreOutcome.restored());
        expect(participant.calls, ['publishVideoTrack:screenShareVideo']);
      },
    );

    test('a joined room names what the browser still refuses', () async {
      final devices = FakeCaptureDevices(isCameraGranted: false);
      final participant = FakeLocalParticipant(
        publications: _live([.microphone]),
      );

      final room = _roomNotifier(
        devices,
        () => _HeldRoom(
          _Room(connectionState: .connected, localParticipant: participant),
        ),
      );

      expect(
        await room.restoreCapture(),
        const CaptureRestoreOutcome.refused(CaptureRefusal(missing: {.camera})),
      );
      expect(participant.calls, ['publishVideoTrack:screenShareVideo']);
    });

    test(
      'a joined room on a device that cannot share a screen does not ask for one',
      () async {
        final devices = FakeCaptureDevices(isScreenCaptureSupported: false);
        final participant = FakeLocalParticipant(
          publications: _live([.camera]),
        );

        final room = _roomNotifier(
          devices,
          () => _HeldRoom(
            _Room(connectionState: .connected, localParticipant: participant),
          ),
        );

        expect(
          await room.restoreCapture(),
          const CaptureRestoreOutcome.restored(),
        );
        expect(devices.asked, [CaptureSource.microphone]);
        expect(participant.calls, ['publishAudioTrack']);
      },
    );
  });
}
