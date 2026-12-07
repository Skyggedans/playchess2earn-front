import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

/// Counts the reads, and answers a different total each time so a refetch is
/// visible in the value rather than only in the call count.
class _CountingMessagesRepository implements MessagesRepository {
  var unreadCountCalls = 0;
  var conversationCalls = 0;

  @override
  Future<int> getUnreadCount() async {
    unreadCountCalls += 1;

    return unreadCountCalls;
  }

  @override
  Future<List<ConversationSummary>> getConversations() async {
    conversationCalls += 1;

    return const [];
  }

  @override
  Future<Conversation> openConversation({required int userId}) =>
      throw UnimplementedError();

  @override
  Future<void> markRead({required int conversationId}) async {}
}

/// A notifications feed the test pushes into, standing in for STOMP.
class _FeedRepository implements NotificationsRepository {
  // Single-subscription on purpose: a broadcast controller drops anything
  // pushed before the notifier has attached, which makes the first arrival in
  // a test vanish and the assertions lie about which push did the work.
  final _feed = StreamController<IList<Notification>>();

  void push(List<Notification> notifications) => _feed.add(notifications.lock);

  /// Closing a single-subscription controller nobody ever listened to returns
  /// a future that never completes, and an awaited tear-down on it times the
  /// test out — which is what the signed-out case does, since it never
  /// subscribes at all.
  void dispose() {
    if (_feed.hasListener) _feed.close();
  }

  @override
  Stream<IList<Notification>> watchForUser(int userId) => _feed.stream;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => const IListConst([]);

  @override
  Future<int> fetchUnreadCount() async => 0;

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

Notification _arrival({required int id, required NotificationType type}) =>
    Notification(id: id, type: type, createdAt: DateTime.utc(2026, 8, 25));

({
  ProviderContainer container,
  _CountingMessagesRepository messages,
  _FeedRepository feed,
})
_harness({User? user = _viewer}) {
  final messages = _CountingMessagesRepository();
  final feed = _FeedRepository();

  final container = ProviderContainer(
    overrides: [
      currentUserProvider.overrideWith((ref) => Future.value(user)),
      messagesRepositoryProvider.overrideWith((ref) => messages),
      notificationsRepositoryProvider.overrideWith((ref) => feed),
    ],
  );

  addTearDown(container.dispose);
  addTearDown(feed.dispose);

  // Every one of these is autoDispose: without a standing listener each is
  // torn down the moment `read` returns, before it can finish loading — and
  // the badge only refetches at all because something is listening to it.
  container.listen(notificationsControllerProvider, (_, _) {});
  container.listen(unreadMessagesCountProvider, (_, _) {});
  container.listen(conversationsProvider, (_, _) {});

  return (container: container, messages: messages, feed: feed);
}

/// Let the arrival travel: the stream emission, the controller's `asyncMap`,
/// the invalidation it triggers and the refetch behind it are four separate
/// turns, and a single microtask only gets through the first.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

/// Waits for [isDone] rather than for a fixed slice of real time: on a loaded
/// CI runner the four turns above can take longer than one [_settle], and a
/// fixed wait then reads the badge before its refetch lands (EG-878).
Future<void> _settleUntil(Future<bool> Function() isDone) async {
  for (final _ in Iterable<int>.generate(100)) {
    if (await isDone()) return;

    await _settle();
  }
}

void main() {
  // The badge used to move only when you opened a thread: nothing subscribed
  // on its behalf, so an arriving message left the header saying zero.
  test(
    'an arriving direct message refetches the badge and the inbox',
    () async {
      final h = _harness();

      await h.container.read(notificationsControllerProvider.future);

      expect(await h.container.read(unreadMessagesCountProvider.future), 1);
      expect(await h.container.read(conversationsProvider.future), isEmpty);

      h.feed.push([_arrival(id: 1, type: .directMessage)]);
      await _settleUntil(
        () async =>
            await h.container.read(unreadMessagesCountProvider.future) == 2 &&
            h.messages.conversationCalls == 2,
      );

      expect(await h.container.read(unreadMessagesCountProvider.future), 2);
      expect(h.messages.conversationCalls, 2);
    },
  );

  // Every other type shares the same feed. Refetching the inbox on a followed
  // or a your-move row would be two requests for nothing, on every arrival.
  test('an unrelated notification leaves both alone', () async {
    final h = _harness();

    await h.container.read(notificationsControllerProvider.future);
    await h.container.read(unreadMessagesCountProvider.future);
    await h.container.read(conversationsProvider.future);

    h.feed.push([_arrival(id: 1, type: .followed)]);
    await _settle();

    expect(h.messages.unreadCountCalls, 1);
    expect(h.messages.conversationCalls, 1);
  });

  // A reconnect re-pushes the whole unread set; without the arrival guard that
  // would refetch the inbox on every socket hiccup.
  test('the same message arriving twice refetches once', () async {
    final h = _harness();

    await h.container.read(notificationsControllerProvider.future);
    await h.container.read(unreadMessagesCountProvider.future);

    h.feed.push([_arrival(id: 7, type: .directMessage)]);
    await _settle();
    await h.container.read(unreadMessagesCountProvider.future);

    final afterFirst = h.messages.unreadCountCalls;

    h.feed.push([_arrival(id: 7, type: .directMessage)]);
    await _settle();
    await h.container.read(unreadMessagesCountProvider.future);

    expect(h.messages.unreadCountCalls, afterFirst);
  });

  test('a signed-out visitor never asks for a count', () async {
    final h = _harness(user: null);

    expect(await h.container.read(unreadMessagesCountProvider.future), 0);
    expect(h.messages.unreadCountCalls, 0);
  });
}
