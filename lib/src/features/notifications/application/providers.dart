import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/notifications/data/api/notifications_api.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/accept_notification_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/clear_all_notifications_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/decline_notification_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/delete_notification_use_case.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/watch_notifications_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';
import 'package:playchess2earn/src/features/user/integration/friends.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
NotificationsRepository notificationsRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return NotificationsRepositoryImpl(
    remoteDataSource: NotificationsRemoteDataSource(
      NotificationsApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
      cancelToken: cancelToken,
    ),
    realtimeDataSource: (userId) => NotificationsRealtimeDataSource(
      ref.watch(
        authorizedStompChannelProvider('/topic/user/$userId/notifications'),
      ),
    ),
  );
}

@riverpod
AcceptNotificationUseCase acceptNotificationUseCase(Ref ref) =>
    AcceptNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
DeclineNotificationUseCase declineNotificationUseCase(Ref ref) =>
    DeclineNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
DeleteNotificationUseCase deleteNotificationUseCase(Ref ref) =>
    DeleteNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
ClearAllNotificationsUseCase clearAllNotificationsUseCase(Ref ref) =>
    ClearAllNotificationsUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
WatchNotificationsUseCase watchNotificationsUseCase(Ref ref) =>
    WatchNotificationsUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
class NotificationsController extends _$NotificationsController {
  Future<void> accept(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(acceptNotificationUseCaseProvider)
        .call(notification: notification),
    onSuccess: () {
      _refreshFriendsFor(notification);
      _refreshChallengesFor(notification);
    },
  );

  Future<void> decline(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(declineNotificationUseCaseProvider)
        .call(notification: notification),
    onSuccess: () {
      _refreshFriendsFor(notification);
      _refreshChallengesFor(notification);
    },
  );

  Future<void> delete(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(deleteNotificationUseCaseProvider)
        .call(notification: notification),
  );

  Future<void> clearAll() => _optimistic(
    (_) => List<Notification>.empty().lock,
    () => ref.read(clearAllNotificationsUseCaseProvider).call(),
  );

  /// Drop a still-open friend-request card from [requesterId] once the request
  /// is accepted/declined from another surface (friends list / profile). The
  /// backend already deletes the row server-side; this clears it from the live
  /// bell (and the unread badge) without waiting for a reload.
  void dismissFriendshipRequest(int requesterId) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      current
          .where(
            (notification) =>
                notification.type != .friendshipRequested ||
                notification.fromUser?.id != requesterId,
          )
          .toList()
          .lock,
    );
  }

  /// Drop a still-open challenge-invite card for [lobbyGameId] once the
  /// challenge is accepted/declined from another surface (the profile's
  /// challenges panel). The backend already deletes the row server-side; this
  /// clears it from the live bell without waiting for a reload.
  void dismissChallenge(String lobbyGameId) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      current
          .where(
            (notification) =>
                notification.type != .inviteToGame ||
                notification.lobbyGame?.id != lobbyGameId,
          )
          .toList()
          .lock,
    );
  }

  /// Merge a notification delivered out-of-band (an FCM push received while the
  /// app is foregrounded) into the live bell, deduped by id so it can't double a
  /// copy the STOMP stream also delivers.
  void mergeIncoming(Notification notification) {
    final current = state.value ?? List<Notification>.empty().lock;

    state = AsyncData(_mergeById(current, [notification].lock));
  }

  /// Apply [update] to the current list immediately, then run [action], rolling
  /// the list back if it fails. Removing or clearing a card must never replace
  /// the whole feed with a spinner or an error state — we stay in AsyncData, so
  /// a failed request only restores the affected item(s), never wipes the bell.
  Future<void> _optimistic(
    IList<Notification> Function(IList<Notification> list) update,
    Future<void> Function() action, {
    void Function()? onSuccess,
  }) async {
    final previous = state.value;

    if (previous == null) return;

    state = AsyncData(update(previous));

    try {
      await action();

      onSuccess?.call();
    } catch (_) {
      // Roll back against the CURRENT list, not the captured snapshot, so a
      // notification that arrived over STOMP during the request survives.
      state = AsyncData(_mergeById(state.value ?? previous, previous));
    }
  }

  IList<Notification> _without(
    IList<Notification> list,
    Notification toRemove,
  ) => list
      .where((notification) => notification.id != toRemove.id)
      .toList()
      .lock;

  IList<Notification> _mergeById(IList<Notification> a, IList<Notification> b) {
    final byId = {
      for (final notification in [...a, ...b]) notification.id: notification,
    };

    return byId.values.toList().lock;
  }

  /// After accepting/declining a friend request from the bell, refetch the
  /// friends lists so the profile reflects the change without a manual reload.
  void _refreshFriendsFor(Notification notification) {
    if (notification.type == .friendshipRequested) {
      refreshFriends(ref);
      refreshFriendRequests(ref);
      refreshFriendStatus(ref);
    }
  }

  /// After accepting/declining a challenge invite from the bell, refetch the
  /// pending challenges so the profile's panel reflects the change without a
  /// manual reload.
  void _refreshChallengesFor(Notification notification) {
    if (notification.type == .inviteToGame) {
      refreshIncomingChallenges(ref);
    }
  }

  /// When a friendship notification first arrives over STOMP, refetch the
  /// affected list: an accepted reply means a new friend; an incoming request
  /// means a new pending request. Guarded by id so reconnect re-pushes (which
  /// resend the whole unread set) don't trigger repeated refetches.
  void _refreshFriendsForArrivals(
    IList<Notification> previous,
    IList<Notification> incoming,
  ) {
    final knownIds = previous.map((notification) => notification.id).toSet();
    final arrivals = incoming.where(
      (notification) => !knownIds.contains(notification.id),
    );

    if (arrivals.any(
      (notification) =>
          notification.type == .friendshipAccepted ||
          notification.type == .friendshipRemoved,
    )) {
      refreshFriends(ref);
      refreshFriendStatus(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .friendshipDeclined,
    )) {
      refreshFriendStatus(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .friendshipRequested,
    )) {
      refreshFriendRequests(ref);
      refreshFriendStatus(ref);
    }

    if (arrivals.any((notification) => notification.type == .followed)) {
      refreshFollowCounts(ref);
    }

    if (arrivals.any((notification) => notification.type == .inviteToGame)) {
      refreshIncomingChallenges(ref);
    }
  }

  @override
  Stream<IList<Notification>> build() async* {
    final authUserAsync = ref.watch(currentUserProvider);

    yield List<Notification>.empty().lock;

    switch (authUserAsync) {
      case AsyncData(value: final authUser) when authUser != null:
        {
          // Keep the repository alive only for authenticated users. Anonymous
          // game viewers must not subscribe to /user/{id}/notifications.
          ref.watch(notificationsRepositoryProvider);

          yield* ref
              .read(watchNotificationsUseCaseProvider)
              .call(userId: authUser.id)
              .asyncMap((newNotifications) async {
                final previousNotifications = await future;

                // Dedup by id: the backend re-pushes the full unread set on every
                // STOMP (re)subscribe, so a blind concat would double tiles and
                // inflate the unread badge after any reconnect. Later entries win,
                // so a fresh push replaces the stale copy.
                final byId = {
                  for (final notification in [
                    ...previousNotifications,
                    ...newNotifications,
                  ])
                    notification.id: notification,
                };

                _refreshFriendsForArrivals(
                  previousNotifications,
                  newNotifications,
                );

                return byId.values.toList().lock;
              });
        }
      default:
        yield List<Notification>.empty().lock;
    }
  }
}

@riverpod
Future<int> unreadNotificationsCount(Ref ref) async {
  final notifications = ref.watch(notificationsControllerProvider);

  return switch (notifications) {
    AsyncData(value: final notifications) =>
      notifications.where((notification) => notification.read == false).length,
    _ => 0,
  };
}
