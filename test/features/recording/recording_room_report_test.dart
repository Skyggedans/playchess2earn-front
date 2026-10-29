import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/repositories/recording_repository.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/get_recording_room_token_use_case.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _gameId = 'g1';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// The token endpoint, minus the network: every ask fails the same way.
class _FailingRepository implements RecordingRepository {
  _FailingRepository(this._error);

  final Object _error;

  @override
  Future<String> getRoomToken(String gameId) async => throw _error;
}

DioException _forbidden() {
  final options = RequestOptions(path: '/game/$_gameId/recording/token');

  return DioException(
    requestOptions: options,
    type: .badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: 403),
  );
}

/// The notifier with a real [Room] and a token fetch that throws [tokenError].
///
/// Built under [WidgetTester.runAsync]: the room arms a periodic timer at
/// construction, and one created under the test's fake clock would fail the
/// test as still pending (see recording_reconnect_test.dart). Listened to so
/// the auto-dispose notifier survives the awaits inside `connect()`.
Future<({ProviderContainer container, _RecordingSink sink})> _harness(
  WidgetTester tester, {
  required Object tokenError,
}) async {
  final sink = _RecordingSink();

  final container = ProviderContainer(
    overrides: [
      clientErrorSinkProvider.overrideWithValue(sink),
      liveKitUrlProvider.overrideWithValue('wss://livekit.test'),
      getRecordingRoomTokenUseCaseProvider.overrideWithValue(
        GetRecordingRoomTokenUseCase(
          recordingRepository: _FailingRepository(tokenError),
        ),
      ),
    ],
  );

  addTearDown(container.dispose);

  await tester.runAsync(() async {
    container.listen(recordingRoomProvider(_gameId), (_, _) {});
  });

  return (container: container, sink: sink);
}

/// Pushes [event] through the room's own emitter, the way its engine would.
///
/// The emitter is an async broadcast stream, so delivery is a microtask away;
/// `emit` itself is internal to livekit, and this is what it does.
Future<void> _emit(WidgetTester tester, Room room, RoomEvent event) async {
  await tester.runAsync(() async {
    room.events.streamCtrl.add(event);

    await Future<void>.delayed(Duration.zero);
  });
}

void main() {
  // The room reads this device's stored spectator choice for the game.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a token fetch that blows up is reported as a connect failure', (
    tester,
  ) async {
    final h = await _harness(tester, tokenError: StateError('no token'));
    final notifier = h.container.read(recordingRoomProvider(_gameId).notifier);

    await tester.runAsync(() => notifier.connect(isSpectator: true));

    expect(
      h.container.read(recordingRoomProvider(_gameId)).error,
      RecordingRoomError.streamUnavailable,
      reason: 'the panel still learns the stream is unavailable',
    );

    final report = h.sink.reports.single;

    expect(report.kind, ClientErrorKind.realtime);
    expect(report.source, 'livekit:connect');
    expect(report.message, 'Bad state: no token');
    expect(report.errorType, 'StateError');
    expect(report.stackTrace, isNotNull);
  });

  /// A 403 is the server saying this viewer may not watch — a decision, not a
  /// failure, and `ProviderScope.retry` draws the same line.
  testWidgets('a refused token is not', (tester) async {
    final h = await _harness(tester, tokenError: _forbidden());
    final notifier = h.container.read(recordingRoomProvider(_gameId).notifier);

    await tester.runAsync(() => notifier.connect(isSpectator: true));

    expect(
      h.container.read(recordingRoomProvider(_gameId)).error,
      RecordingRoomError.streamUnavailable,
    );
    expect(h.sink.reports, isEmpty);
  });

  /// A failed join is what the engine says on the way out of `connect()` — a
  /// signalling failure, then the join failing — before the call throws.
  /// One attempt, one report: the exception `connect()` caught is the one
  /// that says why; the engine's two words for it would be two more rows.
  testWidgets('a failed connect is one report', (tester) async {
    final h = await _harness(tester, tokenError: StateError('no token'));
    final notifier = h.container.read(recordingRoomProvider(_gameId).notifier);
    final room = h.container.read(recordingRoomProvider(_gameId)).room;

    await tester.runAsync(() => notifier.connect(isSpectator: true));
    await _emit(
      tester,
      room,
      RoomDisconnectedEvent(reason: .signalingConnectionFailure),
    );
    await _emit(tester, room, RoomDisconnectedEvent(reason: .joinFailure));

    expect(h.sink.reports, hasLength(1));
    expect(h.sink.reports.single.source, 'livekit:connect');
  });

  testWidgets(
    'a disconnect nobody asked for is reported as the room dropping',
    (tester) async {
      final h = await _harness(tester, tokenError: StateError('unused'));
      final room = h.container.read(recordingRoomProvider(_gameId)).room;

      await _emit(tester, room, RoomConnectedEvent(room: room, metadata: null));
      await _emit(tester, room, RoomDisconnectedEvent(reason: .serverShutdown));

      final report = h.sink.reports.single;

      expect(report.kind, ClientErrorKind.realtime);
      expect(report.source, 'livekit:room');
      expect(report.message, 'disconnected: serverShutdown');
      expect(report.stackTrace, isNull);
    },
  );

  testWidgets('a room that was never joined has nothing to drop', (
    tester,
  ) async {
    final h = await _harness(tester, tokenError: StateError('unused'));
    final room = h.container.read(recordingRoomProvider(_gameId)).room;

    await _emit(tester, room, RoomDisconnectedEvent(reason: .serverShutdown));

    expect(h.sink.reports, isEmpty);
  });

  testWidgets('after a drop, the next join failing is not a second drop', (
    tester,
  ) async {
    final h = await _harness(tester, tokenError: StateError('unused'));
    final room = h.container.read(recordingRoomProvider(_gameId)).room;

    await _emit(tester, room, RoomConnectedEvent(room: room, metadata: null));
    await _emit(tester, room, RoomDisconnectedEvent(reason: .disconnected));
    await _emit(tester, room, RoomDisconnectedEvent(reason: .joinFailure));

    expect(h.sink.reports, hasLength(1));
    expect(h.sink.reports.single.message, 'disconnected: disconnected');
  });

  testWidgets('a room joined again is watched again', (tester) async {
    final h = await _harness(tester, tokenError: StateError('unused'));
    final room = h.container.read(recordingRoomProvider(_gameId)).room;

    await _emit(tester, room, RoomConnectedEvent(room: room, metadata: null));
    await _emit(tester, room, RoomDisconnectedEvent(reason: .roomDeleted));
    await _emit(tester, room, RoomConnectedEvent(room: room, metadata: null));
    await _emit(tester, room, RoomDisconnectedEvent(reason: .serverShutdown));

    expect(h.sink.reports, hasLength(1));
    expect(h.sink.reports.single.message, 'disconnected: serverShutdown');
  });

  /// The server deletes the room at round end, a second tab evicts the first,
  /// moderation removes a participant, hanging up is our own doing, and the
  /// engine sometimes reports no reason at all — none of them is a defect.
  for (final reason in const <DisconnectReason?>[
    .clientInitiated,
    .roomDeleted,
    .duplicateIdentity,
    .participantRemoved,
    null,
  ]) {
    testWidgets('a routine disconnect ($reason) is not', (tester) async {
      final h = await _harness(tester, tokenError: StateError('unused'));
      final room = h.container.read(recordingRoomProvider(_gameId)).room;

      await _emit(tester, room, RoomConnectedEvent(room: room, metadata: null));
      await _emit(tester, room, RoomDisconnectedEvent(reason: reason));

      expect(h.sink.reports, isEmpty);
    });
  }
}
