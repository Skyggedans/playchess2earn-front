import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

const _gameId = 'g1';

/// Drives the sockets' connection signal by hand.
///
/// [isConnectedAtStart] null means "still opening": the stream has no value
/// yet, which is what a page opened during the first connect actually sees.
ProviderContainer _container({
  bool? isConnectedAtStart = true,
  required StreamController<bool> socket,
}) {
  final container = ProviderContainer(
    overrides: [
      realtimeConnectionProvider.overrideWith((ref) {
        ref.onDispose(socket.close);

        return isConnectedAtStart == null
            ? socket.stream
            : Stream<bool>.value(isConnectedAtStart).followedBy(socket.stream);
      }),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

extension _Followed on Stream<bool> {
  Stream<bool> followedBy(Stream<bool> next) async* {
    yield* this;
    yield* next;
  }
}

/// Lets the overridden stream deliver its pending events.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('a page opened while connected reports nothing', () async {
    final socket = StreamController<bool>();
    final container = _container(socket: socket);
    container.listen(gameConnectionProvider(_gameId), (_, _) {});
    await _settle();

    final state = container.read(gameConnectionProvider(_gameId));
    expect(state.isOnline, isTrue);
    expect(state.offlineSince, isNull);
    expect(state.isRestoredNoticeVisible, isFalse);
  });

  test('a socket still opening is not a lost connection', () async {
    final socket = StreamController<bool>();
    final container = _container(isConnectedAtStart: null, socket: socket);
    container.listen(gameConnectionProvider(_gameId), (_, _) {});
    await _settle();

    // The very first connection has not landed yet — nothing was lost.
    socket.add(false);
    await _settle();

    expect(container.read(gameConnectionProvider(_gameId)).isOnline, isTrue);

    // …and arriving for the first time is not a "back online" moment either.
    socket.add(true);
    await _settle();

    expect(
      container.read(gameConnectionProvider(_gameId)).isRestoredNoticeVisible,
      isFalse,
    );
  });

  test('a drop after that first connection is real', () async {
    final socket = StreamController<bool>();
    final container = _container(isConnectedAtStart: null, socket: socket);
    container.listen(gameConnectionProvider(_gameId), (_, _) {});
    await _settle();

    socket.add(true);
    await _settle();
    socket.add(false);
    await _settle();

    expect(container.read(gameConnectionProvider(_gameId)).isOnline, isFalse);
  });

  test(
    'a real drop starts the clock, and returning announces the outage',
    () async {
      final socket = StreamController<bool>();
      final container = _container(socket: socket);
      container.listen(gameConnectionProvider(_gameId), (_, _) {});
      await _settle();

      socket.add(false);
      await _settle();

      final dropped = container.read(gameConnectionProvider(_gameId));
      expect(dropped.isOnline, isFalse);
      expect(dropped.offlineSince, isNotNull);

      socket.add(true);
      await _settle();

      final restored = container.read(gameConnectionProvider(_gameId));
      expect(restored.isOnline, isTrue);
      expect(restored.lastOfflineFor, isNotNull);
      expect(restored.isRestoredNoticeVisible, isTrue);
    },
  );

  test('the notice can be dismissed', () async {
    final socket = StreamController<bool>();
    final container = _container(socket: socket);
    container.listen(gameConnectionProvider(_gameId), (_, _) {});
    await _settle();

    socket.add(false);
    await _settle();
    socket.add(true);
    await _settle();

    container
        .read(gameConnectionProvider(_gameId).notifier)
        .dismissRestoredNotice();

    expect(
      container.read(gameConnectionProvider(_gameId)).isRestoredNoticeVisible,
      isFalse,
    );
  });

  test('retry attempts are counted from the drop', () {
    final droppedAt = DateTime(2026, 8, 8, 12);
    final state = GameConnectionState(isOnline: false, offlineSince: droppedAt);
    final interval = GameConnectionState.retryInterval;

    expect(state.attemptAt(droppedAt), 1);
    expect(state.attemptAt(droppedAt.add(interval)), 2);
    expect(state.attemptAt(droppedAt.add(interval * 2)), 3);
    expect(state.nextRetryIn(droppedAt), interval);
    expect(
      state.nextRetryIn(droppedAt.add(const Duration(seconds: 2))),
      interval - const Duration(seconds: 2),
    );
  });
}
