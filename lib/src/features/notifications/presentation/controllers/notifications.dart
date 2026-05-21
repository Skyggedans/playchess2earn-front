import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/core/router/providers/router.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notifications.g.dart';

@riverpod
NotificationsRepository notificationsRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return NotificationsRepositoryImpl(
    remoteDataSource: NotificationsRemoteDataSource(
      ref.read(restClientProvider(authorized: true)),
      cancelToken: cancelToken,
    ),
    realtimeDataSource: (userId) => NotificationsRealtimeDataSource(
      ref.watch(notificationsChannelProvider(userId)),
    ),
  );
}

@riverpod
class NotificationsController extends _$NotificationsController {
  NotificationsRepository get notificationsRepo =>
      ref.read(notificationsRepositoryProvider);

  Future<void> accept(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await notificationsRepo.accept(notification);

      final gameId = notification.lobbyGame?.id;

      if (gameId != null) {
        ref.read(routerProvider).go('/$gameId');
      }

      return _filterNotifications(notification, previousState);
    });
  }

  Future<void> clearAll() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async => List<Notification>.empty().lock);
  }

  Future<void> decline(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await notificationsRepo.decline(notification);

      return _filterNotifications(notification, previousState);
    });
  }

  Future<void> delete(Notification notification) async {
    final previousState = await future;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await notificationsRepo.delete(notification);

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

  @override
  Stream<IList<Notification>> build() async* {
    final authUserAsync = ref.watch(authControllerProvider);

    // Keep the repository alive
    ref.watch(notificationsRepositoryProvider);

    yield List<Notification>.empty().lock;

    switch (authUserAsync) {
      case AsyncData(value: final authUser) when authUser != null:
        {
          yield* notificationsRepo.watchForUser(authUser.id).asyncMap((
            newNotifications,
          ) async {
            final previousNotifications = await future;

            return [...previousNotifications, ...newNotifications].lock;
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
