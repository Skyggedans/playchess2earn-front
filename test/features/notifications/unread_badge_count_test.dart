import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

/// An inbox with more unread rows than fit on one page — the case the badge
/// used to get wrong, because it counted the loaded list instead of asking.
class _BacklogRepository implements NotificationsRepository {
  _BacklogRepository({required this.unreadTotal});

  final int unreadTotal;
  var unreadCountCalls = 0;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => List.generate(
    page == 0 ? size : 0,
    (index) => Notification(
      id: index + 1,
      type: .yourMove,
      createdAt: DateTime.utc(2026, 8, 20),
    ),
  ).lock;

  @override
  Future<int> fetchUnreadCount() async {
    unreadCountCalls += 1;

    return unreadTotal;
  }

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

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

/// Answers the feed but refuses the count, so the badge has to fall back.
class _CountlessRepository extends _BacklogRepository {
  _CountlessRepository() : super(unreadTotal: 0);

  @override
  Future<int> fetchUnreadCount() async => throw Exception('offline');
}

/// A server that counts for itself: what it answers is what it has written,
/// and a "read" is only written once its request has finished — a moment
/// after the client asked.
class _ServerRepository extends _BacklogRepository {
  _ServerRepository({required int unread})
    : _unread = unread,
      super(unreadTotal: unread);

  int _unread;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => List.generate(
    page == 0 ? _unread : 0,
    (index) => Notification(
      id: index + 1,
      type: .yourMove,
      createdAt: DateTime.utc(2026, 8, 20),
    ),
  ).lock;

  @override
  Future<int> fetchUnreadCount() async => _unread;

  @override
  Future<void> markRead(Notification notification) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));

    _unread -= 1;
  }

  @override
  Future<void> markAllRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));

    _unread = 0;
  }
}

ProviderContainer _container(NotificationsRepository repository, {User? user}) {
  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) => Future.value(user)),
      notificationsRepositoryProvider.overrideWith((ref) => repository),
    ],
  );

  addTearDown(container.dispose);

  // Both are autoDispose: without a standing listener each is torn down the
  // moment `read` returns, before it can finish loading.
  container.listen(notificationsControllerProvider, (_, _) {});
  container.listen(unreadNotificationsCountProvider, (_, _) {});

  return container;
}

/// Reads an autoDispose provider the way a widget would.
///
/// A bare `container.read` drops its subscription the moment it returns, and an
/// autoDispose provider still loading is then torn down before it can answer.
void main() {
  test(
    'the badge counts the whole inbox, not the page the client holds',
    () async {
      final repo = _BacklogRepository(unreadTotal: 137);
      final container = _container(repo, user: _viewer);

      await container.read(notificationsControllerProvider.future);

      expect(
        await container.read(unreadNotificationsCountProvider.future),
        137,
      );
      expect(repo.unreadCountCalls, greaterThan(0));
    },
  );

  test(
    'a failed count falls back to what is visible rather than to zero',
    () async {
      final container = _container(_CountlessRepository(), user: _viewer);

      await container.read(notificationsControllerProvider.future);

      expect(
        await container.read(unreadNotificationsCountProvider.future),
        notificationsPageSize,
      );
    },
  );

  test('a signed-out visitor never asks for a count', () async {
    final repo = _BacklogRepository(unreadTotal: 9);
    final container = _container(repo);

    expect(await container.read(unreadNotificationsCountProvider.future), 0);
    expect(repo.unreadCountCalls, 0);
  });

  // On the stand: four notifications opened one by one lost their dots, and
  // the bell still said 4. The list is updated before the request is sent,
  // the count is re-asked the moment the list changes — so it asked a server
  // that had not written the read yet, and was never asked again.
  test('reading a notification takes it off the badge', () async {
    final container = _container(_ServerRepository(unread: 4), user: _viewer);
    await container.read(notificationsControllerProvider.future);

    expect(await container.read(unreadNotificationsCountProvider.future), 4);

    await container
        .read(notificationsControllerProvider.notifier)
        .markRead(container.read(notificationsControllerProvider).value!.first);

    expect(await container.read(unreadNotificationsCountProvider.future), 3);
  });

  test('"Mark all read" clears the badge', () async {
    final container = _container(_ServerRepository(unread: 4), user: _viewer);

    await container.read(notificationsControllerProvider.future);
    await container
        .read(notificationsControllerProvider.notifier)
        .markAllRead();

    expect(await container.read(unreadNotificationsCountProvider.future), 0);
  });
}
