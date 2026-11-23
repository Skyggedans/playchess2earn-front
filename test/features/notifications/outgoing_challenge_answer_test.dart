import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'alice@test', nickname: 'alice');

/// An empty inbox whose live feed the test pushes into.
class _Notifications implements NotificationsRepository {
  final pushed = StreamController<IList<Notification>>.broadcast();

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => const IListConst([]);

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  Stream<IList<Notification>> watchForUser(int userId) => pushed.stream;

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> decline(Notification notification) async {}

  @override
  Future<void> delete(Notification notification) async {}

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(Notification notification) async {}
}

/// Counts how often the sender's outgoing list is read.
class _Lobby implements LobbyRepository {
  int reads = 0;

  @override
  Future<List<Game>> getOutgoingChallenges() async {
    reads++;

    return const [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// EG-800: the answer to a challenge reaches its sender only as a bell
/// notification, so that is what takes it off "Waiting for an answer".
void main() {
  for (final type in const <NotificationType>[.gameAccepted, .gameDeclined]) {
    test('a ${type.name} notification reads the outgoing list again', () async {
      final notifications = _Notifications();
      final lobby = _Lobby();

      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
          notificationsRepositoryProvider.overrideWith((ref) => notifications),
          lobbyRepositoryProvider.overrideWith((ref) => lobby),
        ],
      );

      addTearDown(container.dispose);
      addTearDown(() => unawaited(notifications.pushed.close()));

      container
        ..listen(notificationsControllerProvider, (_, _) {})
        ..listen(outgoingChallengesControllerProvider, (_, _) {});

      await container.read(notificationsControllerProvider.future);
      await container.read(outgoingChallengesControllerProvider.future);
      await pumpEventQueue();

      expect(lobby.reads, 1);

      notifications.pushed.add(
        [Notification(id: 5, type: type, createdAt: DateTime.utc(2026))].lock,
      );
      await pumpEventQueue();
      await container.read(outgoingChallengesControllerProvider.future);

      expect(lobby.reads, 2);
    });
  }

  test('an unrelated notification leaves the outgoing list alone', () async {
    final notifications = _Notifications();
    final lobby = _Lobby();

    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith((ref) => notifications),
        lobbyRepositoryProvider.overrideWith((ref) => lobby),
      ],
    );

    addTearDown(container.dispose);
    addTearDown(() => unawaited(notifications.pushed.close()));

    container
      ..listen(notificationsControllerProvider, (_, _) {})
      ..listen(outgoingChallengesControllerProvider, (_, _) {});

    await container.read(notificationsControllerProvider.future);
    await container.read(outgoingChallengesControllerProvider.future);
    await pumpEventQueue();

    notifications.pushed.add(
      [
        Notification(id: 6, type: .followed, createdAt: DateTime.utc(2026)),
      ].lock,
    );
    await pumpEventQueue();

    expect(lobby.reads, 1);
  });
}
