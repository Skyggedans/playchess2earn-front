import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._restClient, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final RestClient _restClient;
  final CancelToken? _cancelToken;

  Future<void> accept({required int id}) {
    return _restClient.acceptNotification(id: id, cancelToken: _cancelToken);
  }

  Future<void> clearAll() {
    return _restClient.clearAllNotifications(cancelToken: _cancelToken);
  }

  Future<void> decline({required int id}) {
    return _restClient.declineNotification(id: id, cancelToken: _cancelToken);
  }

  Future<void> delete({required int id}) {
    return _restClient.deleteNotification(id: id, cancelToken: _cancelToken);
  }
}
