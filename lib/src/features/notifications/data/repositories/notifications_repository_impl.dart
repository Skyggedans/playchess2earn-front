import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl
    implements NotificationsRepository, NotificationRetractions {
  NotificationsRepositoryImpl({
    required this._remoteDataSource,
    required this._realtimeDataSource,
    required this._removedIds,
  });

  final NotificationsRemoteDataSource _remoteDataSource;

  final NotificationsRealtimeDataSource Function(int userId)
  _realtimeDataSource;

  /// The raw frames of the user's `/notifications/removed` topic: each a
  /// list of ids.
  final Stream<Object?> Function(int userId) _removedIds;

  @override
  Future<void> accept(Notification notification) async {
    await _remoteDataSource.accept(id: notification.id);
  }

  @override
  Future<void> decline(Notification notification) async {
    await _remoteDataSource.decline(id: notification.id);
  }

  @override
  Future<void> delete(Notification notification) async {
    await _remoteDataSource.delete(id: notification.id);
  }

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async {
    final response = await _remoteDataSource.fetchPage(page: page, size: size);

    return response.page.content
        .map(stompNotificationModelToNotification)
        .toList()
        .lock;
  }

  @override
  Future<int> fetchUnreadCount() async {
    final response = await _remoteDataSource.fetchUnreadCount();

    return response.count;
  }

  @override
  Future<void> markAllRead() async {
    await _remoteDataSource.markAllRead();
  }

  @override
  Future<void> markRead(Notification notification) async {
    await _remoteDataSource.markRead(id: notification.id);
  }

  @override
  Stream<IList<Notification>> watchForUser(int userId) {
    return _realtimeDataSource(userId).watchNotifications().map(
      (notifications) =>
          notifications.map(stompNotificationModelToNotification).toList().lock,
    );
  }

  @override
  Stream<IList<int>> watchRemovedForUser(int userId) => _removedIds(userId).map(
    (frame) =>
        [for (final id in frame as List<Object?>) (id! as num).toInt()].lock,
  );
}
