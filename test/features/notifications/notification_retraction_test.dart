import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

/// An inbox holding one invite and one follow, on a server that can take a
/// row back.
class _Repository implements NotificationsRepository, NotificationRetractions {
  final removed = StreamController<IList<int>>();

  var _unread = 2;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => page > 0
      ? const IListConst([])
      : [
          Notification(
            id: 41,
            type: .inviteToGame,
            createdAt: DateTime.utc(2026, 11, 11, 12),
          ),
          Notification(
            id: 40,
            type: .followed,
            createdAt: DateTime.utc(2026, 11, 11, 11),
          ),
        ].lock;

  @override
  Future<int> fetchUnreadCount() async => _unread;

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Stream<IList<int>> watchRemovedForUser(int userId) => removed.stream;

  /// The challenger withdrew: the server deletes the invite and says so.
  void withdrawInvite() {
    _unread = 1;
    removed.add([41].lock);
  }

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

/// EG-736, found by walking every notification with two accounts: black
/// challenged white and then withdrew. The server deleted the invite; white's
/// open centre kept the row, with an Accept that could only answer "the
/// challenge may have been withdrawn", until the page was reloaded.
void main() {
  test(
    'an invite the server took back leaves the open centre and the count',
    () async {
      final repository = _Repository();

      final container = ProviderContainer(
        overrides: [
          currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
          notificationsRepositoryProvider.overrideWith((ref) => repository),
        ],
      );

      addTearDown(container.dispose);
      // Not awaited: nothing is listening by the time the container is gone.
      addTearDown(() => unawaited(repository.removed.close()));

      container.listen(notificationsControllerProvider, (_, _) {});
      container.listen(unreadNotificationsCountProvider, (_, _) {});

      await container.read(notificationsControllerProvider.future);
      await pumpEventQueue();

      List<int> ids() => [
        for (final row
            in container.read(notificationsControllerProvider).value!)
          row.id,
      ];

      expect(ids(), [41, 40]);
      expect(await container.read(unreadNotificationsCountProvider.future), 2);

      repository.withdrawInvite();
      await pumpEventQueue();

      expect(ids(), [40]);
      expect(await container.read(unreadNotificationsCountProvider.future), 1);
    },
  );
}
