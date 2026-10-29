import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:livekit_client/livekit_client.dart'
    as livekit
    show ConnectionState;
import 'package:playchess2earn/src/features/recording/application/missing_capture.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';

import 'support/fake_local_participant.dart';

const _gameId = 'g1';

/// The player's live publications of [sources]: what the room has on the air.
List<FakeLocalPublication> _live(Iterable<TrackSource> sources) =>
    sources.map(FakeLocalPublication.new).toList();

Set<CaptureSource> _missing(
  FakeLocalParticipant? participant, {
  bool isJoined = true,
  bool isConnecting = false,
  bool isScreenCapable = true,
}) => missingCaptureOf(
  participant,
  isJoined: isJoined,
  isConnecting: isConnecting,
  isScreenCapable: isScreenCapable,
);

/// The room as the game page holds it, minus LiveKit: joined or not, with the
/// player's side of it, and the change notice every room event raises.
class _Room extends Fake implements Room {
  _Room({required this.connectionState, this.localParticipant});

  @override
  livekit.ConnectionState connectionState;

  @override
  final LocalParticipant? localParticipant;

  final List<VoidCallback> _listeners = [];

  int get listenerCount => _listeners.length;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  /// What the room does on every event: tells whoever listens.
  void changed() => [..._listeners].forEach((listener) => listener());
}

/// The game's room notifier over [_room], with none of its join.
class _HeldRoom extends RecordingRoom {
  _HeldRoom(this._room);

  final Room _room;

  @override
  RecordingRoomState build(String gameId) => RecordingRoomState(room: _room);
}

/// [_HeldRoom] while its first publish is still in flight.
class _PublishingRoom extends _HeldRoom {
  _PublishingRoom(super.room);

  @override
  RecordingRoomState build(String gameId) =>
      RecordingRoomState(room: _room, isConnecting: true);
}

ProviderContainer _container(RecordingRoom Function() room) {
  final container = ProviderContainer(
    overrides: [
      isScreenCaptureSupportedProvider.overrideWithValue(true),
      recordingRoomProvider(_gameId).overrideWith(room),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

void main() {
  test('a room still publishing misses nothing', () {
    expect(_missing(FakeLocalParticipant(), isConnecting: true), isEmpty);
  });

  test('a room not joined misses nothing', () {
    expect(_missing(FakeLocalParticipant(), isJoined: false), isEmpty);
  });

  test('a room without a local participant misses nothing', () {
    expect(_missing(null), isEmpty);
  });

  test(
    'a reloaded page that published camera and microphone misses the screen',
    () {
      final participant = FakeLocalParticipant(
        publications: _live([.camera, .microphone]),
      );

      expect(_missing(participant), {CaptureSource.screen});
    },
  );

  test('a muted microphone counts as missing', () {
    final participant = FakeLocalParticipant(
      publications: [
        ..._live([.camera, .screenShareVideo]),
        FakeLocalPublication(.microphone, isMuted: true),
      ],
    );

    expect(_missing(participant), {CaptureSource.microphone});
  });

  test('a device that cannot share a screen is not missing one', () {
    final participant = FakeLocalParticipant(
      publications: _live([.camera, .microphone]),
    );

    expect(_missing(participant, isScreenCapable: false), isEmpty);
  });

  group("the game's room", () {
    test(
      'what is missing follows the room as the browser ends a source',
      () async {
        final participant = FakeLocalParticipant(
          publications: _live([.camera, .microphone, .screenShareVideo]),
        );

        final room = _Room(
          connectionState: .connected,
          localParticipant: participant,
        );

        final container = _container(() => _HeldRoom(room));
        final seen = <Set<CaptureSource>>[];

        container.listen(
          missingCaptureProvider(_gameId),
          (_, next) => seen.add(next),
          fireImmediately: true,
        );

        // The browser's own Stop sharing: livekit unpublishes the screen and
        // the room tells its listeners.
        await participant.removePublishedTrack('pub-screenShareVideo');
        room.changed();

        // An event that changes nothing here — a remote participant's mute,
        // say — is not a new answer.
        room.changed();

        expect(seen, [
          <CaptureSource>{},
          {CaptureSource.screen},
        ]);
      },
    );

    test('a room reconnecting misses nothing until it is back', () {
      final room = _Room(
        connectionState: .connected,
        localParticipant: FakeLocalParticipant(
          publications: _live([.camera, .microphone]),
        ),
      );

      final container = _container(() => _HeldRoom(room));

      container.listen(missingCaptureProvider(_gameId), (_, _) {});

      expect(container.read(missingCaptureProvider(_gameId)), {
        CaptureSource.screen,
      });

      room
        ..connectionState = .reconnecting
        ..changed();

      expect(container.read(missingCaptureProvider(_gameId)), isEmpty);

      room
        ..connectionState = .connected
        ..changed();

      expect(container.read(missingCaptureProvider(_gameId)), {
        CaptureSource.screen,
      });
    });

    test('a room on its first publish misses nothing', () {
      final room = _Room(
        connectionState: .connected,
        localParticipant: FakeLocalParticipant(),
      );

      final container = _container(() => _PublishingRoom(room));

      expect(container.read(missingCaptureProvider(_gameId)), isEmpty);
    });

    test('the room is not listened to once nobody asks', () async {
      final room = _Room(
        connectionState: .connected,
        localParticipant: FakeLocalParticipant(),
      );

      final container = _container(() => _HeldRoom(room));

      // Keeps the room alone alive, as the page's camera tiles do.
      container.listen(recordingRoomProvider(_gameId), (_, _) {});

      final missing = container.listen(
        missingCaptureProvider(_gameId),
        (_, _) {},
      );

      expect(room.listenerCount, 1);

      missing.close();
      await pumpEventQueue();

      expect(room.listenerCount, 0);
    });
  });
}
