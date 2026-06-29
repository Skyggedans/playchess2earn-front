import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/notifications/data/api/notifications_api.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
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
class NotificationsController extends _$NotificationsController {
  NotificationsRepository get _notificationsRepo =>
      ref.read(notificationsRepositoryProvider);

  Future<void> accept(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _notificationsRepo.accept(notification);

      _refreshFriendsFor(notification);

      return _filterNotifications(notification, previousState);
    });
  }

  Future<void> clearAll() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _notificationsRepo.clearAll();

      return List<Notification>.empty().lock;
    });
  }

  Future<void> decline(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _notificationsRepo.decline(notification);

      _refreshFriendsFor(notification);

      return _filterNotifications(notification, previousState);
    });
  }

  Future<void> delete(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _notificationsRepo.delete(notification);

      return _filterNotifications(notification, previousState);
    });
  }

  Future<IList<Notification>> _filterNotifications(
    Notification notificationToExclude,
    IList<Notification> previousState,
  ) async {
    return previousState
        .where((notification) => notification.id != notificationToExclude.id)
        .toList()
        .lock;
  }

  /// After accepting/declining a friend request from the bell, refetch the
  /// friends lists so the profile reflects the change without a manual reload.
  void _refreshFriendsFor(Notification notification) {
    if (notification.type == .friendshipRequested) {
      refreshFriends(ref);
      refreshFriendRequests(ref);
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
      (notification) => notification.type == .friendshipAccepted,
    )) {
      refreshFriends(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .friendshipRequested,
    )) {
      refreshFriendRequests(ref);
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

          yield* _notificationsRepo.watchForUser(authUser.id).asyncMap((
            newNotifications,
          ) async {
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

            _refreshFriendsForArrivals(previousNotifications, newNotifications);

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
