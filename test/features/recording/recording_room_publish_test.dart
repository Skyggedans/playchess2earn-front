import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_capture.dart';

const _gameId = 'g1';

const _me = User(id: 7, nickname: 'player');

/// A publication nobody here reads: the room only needs one handed back.
class _FakePublication<T extends LocalTrack>
    implements LocalTrackPublication<T> {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// The player's side of the room: records what was published and what was
/// opened, in one log, in order, and takes who may subscribe without logging
/// it (spectator_permissions_test.dart pins that). Anything else is a
/// miswiring.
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
  void setTrackSubscriptionPermissions({
    required bool allParticipantsAllowed,
    List<ParticipantTrackPermission> trackPermissions = const [],
  }) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// A LiveKit room that joins nothing. Its join answers at once, or, when it
/// [_isJoinHeld], when the test admits or refuses it, as the server would.
/// [localParticipant] is the player's side of it.
class _FakeRoom implements Room {
  _FakeRoom({this._participant, this._isJoinHeld = false});

  final LocalParticipant? _participant;
  final bool _isJoinHeld;
  final Completer<void> _join = Completer<void>();
  final EventsEmitter<RoomEvent> _events = EventsEmitter<RoomEvent>();

  /// Whether the room's owner has torn it down.
  bool isDisconnected = false;

  /// The server lets the held join in.
  void admit() => _join.complete();

  /// The held join fails, as one cut short by the room's own teardown does.
  void refuse() => _join.completeError(Exception('left while joining'));

  @override
  livekit.ConnectionState get connectionState => .disconnected;

  @override
  LocalParticipant? get localParticipant => _participant;

  /// Nobody else is in it.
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
    if (_isJoinHeld) await _join.future;
  }

  @override
  EventsListener<RoomEvent> createListener({bool synchronized = false}) =>
      EventsListener(_events, synchronized: synchronized);

  @override
  Future<void> disconnect() async {
    isDisconnected = true;
  }

  @override
  Future<bool> dispose() async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

/// The game's room, joining [_room] rather than a LiveKit server; the rest of
/// it — the join, the hand-over, the publish — is the real one.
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

/// One app: the capture devices behind the grant, a signed-in player, and the
/// room of game [_gameId], which joins [room].
Future<ProviderContainer> _app(FakeCaptureDevices devices, Room room) async {
  final container = ProviderContainer(
    overrides: [
      captureDevicesRepositoryProvider.overrideWithValue(devices),
      currentUserProvider.overrideWith((ref) async => _me),
      isShownToSpectatorsByDefaultProvider.overrideWithValue(false),
      liveKitUrlProvider.overrideWithValue('wss://livekit.test'),
      getRecordingRoomTokenUseCaseProvider.overrideWithValue(
        GetRecordingRoomTokenUseCase(recordingRepository: _Tokens()),
      ),
      recordingRoomProvider(_gameId).overrideWith(() => _JoiningRoom(room)),
    ],
  );

  addTearDown(container.dispose);

  // Listened for the whole test, as the app keeps it: riverpod pauses the
  // listeners of a provider nobody listens to.
  container.listen(captureGrantProvider, (_, _) {});
  await container.read(currentUserProvider.future);

  return container;
}

/// Holds a grant asked in a click for [seat], as a seat the server took does.
Future<CaptureGrant> _hold(
  ProviderContainer container,
  CaptureSeat seat,
) async {
  final notifier = container.read(captureGrantProvider.notifier);

  await notifier.request();
  notifier.holdFor(seat);

  // Typed by hand: inferred from this function's `FutureOr` return, the read's
  // state type is not the provider's, and riverpod fails inside `listen`.
  return container.read<CaptureGrant?>(captureGrantProvider)!;
}

/// The player's room of game [_gameId] joins, as the game page drives it, and
/// stays watched until the returned subscription is closed — the page leaving.
({ProviderSubscription<RecordingRoomState> page, Future<void> joining}) _join(
  ProviderContainer container,
) {
  final page = container.listen(recordingRoomProvider(_gameId), (_, _) {});

  final joining = container
      .read(recordingRoomProvider(_gameId).notifier)
      .connect(isSpectator: false);

  return (page: page, joining: joining);
}

/// Whether [track] was handed back to the browser.
bool _isStopped(LocalTrack track) => FakeCaptureDevices().isStopped(track);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

  group("the game's room and the grant held for it", () {
    test(
      'the room takes the grant held for its game and publishes it, the screen first',
      () async {
        final devices = FakeCaptureDevices();
        final participant = _FakeParticipant();

        final container = await _app(
          devices,
          _FakeRoom(participant: participant),
        );

        await _hold(container, const .seated(_gameId));
        await _join(container).joining;

        expect(participant.calls, [
          devices.opened[CaptureSource.screen],
          devices.opened[CaptureSource.camera],
          devices.opened[CaptureSource.microphone],
        ]);
        expect(container.read(captureGrantProvider), isNull);
        expect(devices.opened.values.where(devices.isStopped), isEmpty);
      },
    );

    test('a room for another game leaves the grant held for its own', () async {
      final devices = FakeCaptureDevices();
      final participant = _FakeParticipant();

      final container = await _app(
        devices,
        _FakeRoom(participant: participant),
      );

      final grant = await _hold(container, const .seated('g2'));

      await _join(container).joining;

      expect(participant.calls, [TrackSource.camera, TrackSource.microphone]);
      expect(container.read(captureGrantProvider), grant);
      expect(devices.opened.values.where(devices.isStopped), isEmpty);
    });

    test(
      'a room joined without a local participant leaves the grant held for the next room',
      () async {
        final devices = FakeCaptureDevices();
        final container = await _app(devices, _FakeRoom());
        final grant = await _hold(container, const .seated(_gameId));

        await _join(container).joining;

        expect(container.read(captureGrantProvider), grant);
        expect(devices.opened.values.where(devices.isStopped), isEmpty);
      },
    );

    test(
      'a room the page left while it was joining leaves the grant held for the next room',
      () async {
        final devices = FakeCaptureDevices();
        final participant = _FakeParticipant();
        final room = _FakeRoom(participant: participant, isJoinHeld: true);
        final container = await _app(devices, room);
        final grant = await _hold(container, const .seated(_gameId));
        final (:page, :joining) = _join(container);

        await pumpEventQueue();
        page.close();
        await pumpEventQueue();

        expect(room.isDisconnected, isTrue, reason: 'the page took it down');

        // The join the server answers after the page left publishes nothing,
        // and the connect ends without writing to a room nobody reads.
        room.admit();
        await joining;

        expect(participant.calls, isEmpty);
        expect(container.read(captureGrantProvider), grant);
        expect(devices.opened.values.where(devices.isStopped), isEmpty);
      },
    );

    test(
      'a join that fails after the page left ends quietly and leaves the grant held',
      () async {
        final devices = FakeCaptureDevices();
        final room = _FakeRoom(
          participant: _FakeParticipant(),
          isJoinHeld: true,
        );

        final container = await _app(devices, room);
        final grant = await _hold(container, const .seated(_gameId));
        final (:page, :joining) = _join(container);

        await pumpEventQueue();
        page.close();
        await pumpEventQueue();

        room.refuse();
        await joining;

        expect(container.read(captureGrantProvider), grant);
      },
    );
  });
}
