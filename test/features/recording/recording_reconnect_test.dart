import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/recording_mini_tile.dart';

const _gameId = 'g1';

/// The shared room, minus the network: counts how often a consumer asked it
/// to connect.
class _CountingRoom extends RecordingRoom {
  _CountingRoom(this._room);

  final Room _room;
  int connectRequests = 0;

  @override
  RecordingRoomState build(String gameId) => RecordingRoomState(room: _room);

  @override
  Future<void> connect({required bool isSpectator}) async {
    connectRequests++;
  }
}

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container, {
  required bool isConnectable,
}) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(
          body: RecordingMiniTile(
            gameId: _gameId,
            nickname: 'you',
            isSpectator: false,
            isConnectable: isConnectable,
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// A [Room] built outside the test's fake clock: its engine arms a periodic
/// timer at construction, and one created under the fake clock would fail the
/// test as still pending — the engine only cancels it after network cleanup.
Future<Room> _realRoom(WidgetTester tester) async {
  late final Room room;

  await tester.runAsync(() async => room = Room());

  return room;
}

void main() {
  testWidgets('a round that becomes joinable again asks for the room again', (
    tester,
  ) async {
    final room = _CountingRoom(await _realRoom(tester));
    final container = ProviderContainer(
      overrides: [recordingRoomProvider(_gameId).overrideWith(() => room)],
    );

    addTearDown(container.dispose);

    // Round 1 live: one request. The server deletes the LiveKit room when the
    // round ends and creates a new one for the rematch; the tile stays mounted
    // through all of it, so a once-only latch left round 2 dark.
    await _pump(tester, container, isConnectable: true);

    expect(room.connectRequests, 1);

    await _pump(tester, container, isConnectable: false);
    await _pump(tester, container, isConnectable: true);

    expect(room.connectRequests, 2);
  });

  testWidgets('a rebuild while joinable does not ask twice', (tester) async {
    final room = _CountingRoom(await _realRoom(tester));
    final container = ProviderContainer(
      overrides: [recordingRoomProvider(_gameId).overrideWith(() => room)],
    );

    addTearDown(container.dispose);

    await _pump(tester, container, isConnectable: true);
    await _pump(tester, container, isConnectable: true);

    expect(room.connectRequests, 1);
  });
}
