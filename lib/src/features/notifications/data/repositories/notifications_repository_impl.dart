import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/mappers/notification_mapper.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    required this._remoteDataSource,
    required this._realtimeDataSource,
  });

  final NotificationsRemoteDataSource _remoteDataSource;

  final NotificationsRealtimeDataSource Function(int userId)
  _realtimeDataSource;

  @override
  Future<void> accept(Notification notification) async {
    await _remoteDataSource.accept(id: notification.id);
  }

  @override
  Future<void> clearAll() async {
    await _remoteDataSource.clearAll();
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
}
