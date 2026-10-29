import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/application/spectator_access.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_capture.dart';
import 'support/fake_local_participant.dart';

const _gameId = 'g1';

const _me = User(id: 1, nickname: 'player');

/// Someone else in the room, as the server names them: the opponent is
/// `player-<id>`, a spectator `spectator-<random>`, the recorder neither.
class _Remote extends Fake implements RemoteParticipant {
  _Remote(this.identity);

  @override
  final String identity;
}

class _RemotePublication extends Fake
    implements RemoteTrackPublication<RemoteTrack> {}

class _Track extends Fake implements Track {}

/// A LiveKit room that joins nothing: connected from its join on, with
/// [localParticipant] as this player's side of it and the server's word for
/// who else comes and whether the room came back.
class _JoinableRoom extends Fake implements Room {
  _JoinableRoom(this.localParticipant, {Iterable<String> present = const []}) {
    present.forEach(_admit);
  }

  @override
  final LocalParticipant localParticipant;

  final EventsEmitter<RoomEvent> _events = EventsEmitter<RoomEvent>();

  final Map<String, RemoteParticipant> _remotes = {};

  bool _isJoined = false;

  @override
  livekit.ConnectionState get connectionState =>
      _isJoined ? .connected : .disconnected;

  @override
  UnmodifiableMapView<String, RemoteParticipant> get remoteParticipants =>
      UnmodifiableMapView(_remotes);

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

  /// [identity] joins, and the server tells the room so.
  Future<void> join(String identity) async {
    _events.streamCtrl.add(
      ParticipantConnectedEvent(participant: _admit(identity)),
    );
    await pumpEventQueue();
  }

  /// The room came back after its link dropped.
  Future<void> reconnect() async {
    _events.streamCtrl.add(const RoomReconnectedEvent());
    await pumpEventQueue();
  }

  RemoteParticipant _admit(String identity) =>
      _remotes[identity] = _Remote(identity);
}

/// The game's room joining [_room] rather than a LiveKit server; the rest of
/// it — the join, the publish, who may subscribe — is the real one.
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

/// A game whose room joins [room], kept watched as the game page keeps it,
/// for a player whose settings keep them hidden from spectators by default.
ProviderContainer _game(_JoinableRoom room) {
  final container = ProviderContainer(
    overrides: [
      captureDevicesRepositoryProvider.overrideWithValue(FakeCaptureDevices()),
      clientErrorSinkProvider.overrideWithValue(const SilentClientErrorSink()),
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

  container.listen(recordingRoomProvider(_gameId), (_, _) {});

  return container;
}

Future<void> _connect(
  ProviderContainer container, {
  bool isSpectator = false,
}) => container
    .read(recordingRoomProvider(_gameId).notifier)
    .connect(isSpectator: isSpectator);

/// Whom the last permissions [participant] set name, one by one.
List<String> _named(FakeLocalParticipant participant) =>
    participant.lastPermissions
        ?.map((permission) => permission.participantIdentity)
        .toList() ??
    const [];

/// How often [participant] has set who may subscribe.
int _sets(FakeLocalParticipant participant) =>
    participant.calls.where((call) => call == _set).length;

const _set = 'setTrackSubscriptionPermissions';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a player hidden from spectators lets only the opponent subscribe', () {
    final participant = FakeLocalParticipant();

    applySpectatorAccess(
      participant,
      isVisible: false,
      remoteIdentities: ['player-2'],
    );

    expect(participant.lastAllParticipantsAllowed, isFalse);
    expect(_named(participant), ['player-2']);
    expect(participant.lastPermissions!.single.allTracksAllowed, isTrue);
  });

  test('only players are named, never a spectator or the recorder', () {
    final participant = FakeLocalParticipant();

    applySpectatorAccess(
      participant,
      isVisible: false,
      remoteIdentities: ['player-2', 'spectator-ab12cd', 'EG_x1'],
    );

    expect(participant.lastAllParticipantsAllowed, isFalse);
    expect(_named(participant), ['player-2']);
  });

  test('a player who lets spectators see them allows everyone', () {
    final participant = FakeLocalParticipant();

    applySpectatorAccess(
      participant,
      isVisible: true,
      remoteIdentities: ['player-2', 'spectator-ab12cd'],
    );

    expect(participant.lastAllParticipantsAllowed, isTrue);
    expect(participant.lastPermissions, isEmpty);
  });

  test('the permissions are set before the first track is published', () async {
    final participant = FakeLocalParticipant();

    final error = await publishPlayerMedia(
      participant,
      CaptureGrant(
        camera: fakeVideoTrack(.camera),
        microphone: fakeAudioTrack(),
        screen: fakeVideoTrack(.screenShareVideo),
      ),
      remoteIdentities: ['player-2'],
    );

    expect(error, isNull);
    expect(participant.calls, [
      _set,
      'publishVideoTrack:screenShareVideo',
      'publishVideoTrack:camera',
      'publishAudioTrack',
    ]);

    // Hidden unless the player said otherwise.
    expect(participant.lastAllParticipantsAllowed, isFalse);
    expect(_named(participant), ['player-2']);
  });

  test('a player joining after us, or a reconnect, sets them again', () {
    final someone = _Remote('player-2');

    expect(
      needsSpectatorAccessAgain(
        ParticipantConnectedEvent(participant: someone),
      ),
      isTrue,
    );
    expect(needsSpectatorAccessAgain(const RoomReconnectedEvent()), isTrue);

    // A room still reconnecting has no link to send them on.
    expect(needsSpectatorAccessAgain(const RoomReconnectingEvent()), isFalse);
    expect(
      needsSpectatorAccessAgain(
        TrackSubscribedEvent(
          participant: someone,
          publication: _RemotePublication(),
          track: _Track(),
        ),
      ),
      isFalse,
    );
  });

  group("a player's room", () {
    test(
      'names the opponent already there before its first track goes out',
      () async {
        final participant = FakeLocalParticipant();
        final room = _JoinableRoom(participant, present: ['player-2']);

        await _connect(_game(room));

        expect(participant.calls.first, _set);
        expect(participant.lastAllParticipantsAllowed, isFalse);
        expect(_named(participant), ['player-2']);
      },
    );

    test('takes a flip during the game at once', () async {
      final participant = FakeLocalParticipant();
      final container = _game(
        _JoinableRoom(participant, present: ['player-2']),
      );

      await _connect(container);

      final access = container.read(spectatorAccessProvider(_gameId).notifier);

      access.set(isVisible: true);

      expect(participant.lastAllParticipantsAllowed, isTrue);
      expect(participant.lastPermissions, isEmpty);

      access.set(isVisible: false);

      expect(participant.lastAllParticipantsAllowed, isFalse);
      expect(_named(participant), ['player-2']);
    });

    test(
      'lets in an opponent who joins later, and sets it all again when the room comes back',
      () async {
        final participant = FakeLocalParticipant();
        final room = _JoinableRoom(participant);

        await _connect(_game(room));

        expect(_named(participant), isEmpty);

        await room.join('player-2');

        expect(participant.lastAllParticipantsAllowed, isFalse);
        expect(_named(participant), ['player-2']);

        // Spectators join hidden, so none is ever announced; were one to be,
        // it would still be left out.
        await room.join('spectator-ab12cd');

        expect(_named(participant), ['player-2']);

        final before = _sets(participant);

        await room.reconnect();

        expect(_sets(participant), before + 1);
        expect(_named(participant), ['player-2']);
      },
    );
  });

  test("a spectator's room limits nobody", () async {
    final participant = FakeLocalParticipant();
    final room = _JoinableRoom(participant);
    final container = _game(room);

    await _connect(container, isSpectator: true);
    await room.join('player-2');
    await room.reconnect();
    container
        .read(spectatorAccessProvider(_gameId).notifier)
        .set(isVisible: true);

    expect(participant.calls, isNot(contains(_set)));
  });
}
