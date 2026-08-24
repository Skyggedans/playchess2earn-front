import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/notifications/data/api/notifications_api.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._notificationsApi, {this._cancelToken});

  final NotificationsApi _notificationsApi;
  final CancelToken? _cancelToken;

  Future<void> accept({required int id}) {
    return _notificationsApi.acceptNotification(
      id: id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> clearAll() {
    return _notificationsApi.clearAllNotifications(cancelToken: _cancelToken);
  }

  Future<void> decline({required int id}) {
    return _notificationsApi.declineNotification(
      id: id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> delete({required int id}) {
    return _notificationsApi.deleteNotification(
      id: id,
      cancelToken: _cancelToken,
    );
  }

  Future<NotificationsResponse> fetchPage({
    required int page,
    required int size,
  }) {
    return _notificationsApi.getNotifications(
      page: page,
      size: size,
      cancelToken: _cancelToken,
    );
  }

  Future<UnreadCountModel> fetchUnreadCount() {
    return _notificationsApi.getUnreadCount(cancelToken: _cancelToken);
  }

  Future<void> markAllRead() {
    return _notificationsApi.markAllRead(cancelToken: _cancelToken);
  }

  Future<void> markRead({required int id}) {
    return _notificationsApi.markRead(id: id, cancelToken: _cancelToken);
  }
}
