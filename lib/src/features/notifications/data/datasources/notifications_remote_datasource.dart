import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/notifications/data/api/notifications_api.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(
    this._notificationsApi, {
    CancelToken? cancelToken,
  }) : _cancelToken = cancelToken;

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
}
