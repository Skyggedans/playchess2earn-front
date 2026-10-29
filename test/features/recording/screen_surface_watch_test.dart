import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_capture.dart';
import 'support/fake_local_participant.dart';

const _gameId = 'g1';

const _me = User(id: 7, nickname: 'player');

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
/// it — the join, the publish, the watch — is the real one.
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

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// A player's game whose room joins [participant] over [devices], reporting
/// what fails to [sink]; watched for the whole test, as the game page keeps it.
ProviderContainer _playerGame(
  FakeCaptureDevices devices,
  FakeLocalParticipant participant, {
  ClientErrorSink sink = const SilentClientErrorSink(),
}) {
  final container = ProviderContainer(
    overrides: [
      captureDevicesRepositoryProvider.overrideWithValue(devices),
      clientErrorSinkProvider.overrideWithValue(sink),
      currentUserProvider.overrideWith((ref) async => _me),
      isShownToSpectatorsByDefaultProvider.overrideWithValue(false),
      liveKitUrlProvider.overrideWithValue('wss://livekit.test'),
      getRecordingRoomTokenUseCaseProvider.overrideWithValue(
        GetRecordingRoomTokenUseCase(recordingRepository: _Tokens()),
      ),
      recordingRoomProvider(
        _gameId,
      ).overrideWith(() => _JoiningRoom(_JoinableRoom(participant))),
    ],
  );

  container.listen(recordingRoomProvider(_gameId), (_, _) {});

  return container;
}

/// A desktop player with everything a Full game asks on the air: [screen],
/// the camera and the microphone.
FakeLocalParticipant _sharing(LocalVideoTrack screen) => FakeLocalParticipant(
  publications: [
    FakeLocalPublication(.screenShareVideo, track: screen),
    FakeLocalPublication(.camera),
    FakeLocalPublication(.microphone),
  ],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a screen switched to a tab or a window is unpublished', () async {
    final devices = FakeCaptureDevices();
    final screen = fakeVideoTrack(.screenShareVideo);
    final participant = _sharing(screen);

    devices.switchToTabOrWindow(screen);

    // Still live, so neither the SDK nor the server would ever see it gone:
    // taken off the air, it reads as missing to both.
    expect(await dropScreenIfNotWhole(participant, devices), isTrue);
    expect(participant.calls, ['removePublishedTrack:pub-screenShareVideo']);
    expect(participant.getTrackPublicationBySource(.screenShareVideo), isNull);
  });

  test('the whole screen stays published', () async {
    final devices = FakeCaptureDevices();
    final participant = _sharing(fakeVideoTrack(.screenShareVideo));

    expect(await dropScreenIfNotWhole(participant, devices), isFalse);
    expect(participant.calls, isEmpty);
  });

  test('with no screen published nothing is checked', () async {
    final devices = FakeCaptureDevices();
    final participant = FakeLocalParticipant(
      publications: [
        FakeLocalPublication(.camera),
        FakeLocalPublication(.microphone),
      ],
    );

    expect(await dropScreenIfNotWhole(participant, devices), isFalse);
    expect(participant.calls, isEmpty);
  });

  // A fake clock, for the two seconds between checks.
  testWidgets(
    "a player's room checks the screen every two seconds once it has published, and stops with the room",
    (tester) async {
      final devices = FakeCaptureDevices();
      final screen = fakeVideoTrack(.screenShareVideo);
      final participant = _sharing(screen);
      final container = _playerGame(devices, participant);

      await container
          .read(recordingRoomProvider(_gameId).notifier)
          .connect(isSpectator: false);

      const published = [
        'setTrackSubscriptionPermissions',
        'setCameraEnabled:true',
        'setMicrophoneEnabled:true',
      ];

      expect(participant.calls, published);

      // A check on the whole screen leaves it on the air.
      await tester.pump(const Duration(seconds: 2));

      expect(participant.calls, published);

      devices.switchToTabOrWindow(screen);
      await tester.pump(const Duration(seconds: 2));

      expect(participant.calls, [
        ...published,
        'removePublishedTrack:pub-screenShareVideo',
      ]);

      // Disposed inside the test, before its pending-timer check: a watch
      // that outlived the room would fail it.
      container.dispose();
    },
  );

  testWidgets(
    'an unpublish that fails partway is reported once and not tried again, the screen being gone from the room already',
    (tester) async {
      final devices = FakeCaptureDevices();
      final screen = fakeVideoTrack(.screenShareVideo);
      final sink = _RecordingSink();

      final participant = _sharing(screen)
        ..unpublishFailure = Exception('renegotiation failed');

      final container = _playerGame(devices, participant, sink: sink);

      await container
          .read(recordingRoomProvider(_gameId).notifier)
          .connect(isSpectator: false);

      devices.switchToTabOrWindow(screen);
      await tester.pump(const Duration(seconds: 2));

      final report = sink.reports.single;

      expect(report.kind, ClientErrorKind.realtime);
      expect(report.source, 'livekit:drop-screen');
      expect(report.message, contains('renegotiation failed'));

      // The next check finds no screen published, so there is nothing to
      // drop again and nothing more to report.
      await tester.pump(const Duration(seconds: 2));

      expect(
        participant.calls.where((call) => call.startsWith('removePublished')),
        ['removePublishedTrack:pub-screenShareVideo'],
      );
      expect(sink.reports, hasLength(1));

      container.dispose();
    },
  );
}
