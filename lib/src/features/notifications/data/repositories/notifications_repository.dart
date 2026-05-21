import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

class NotificationsRepository {
  NotificationsRepository(this.ref) {
    ref.onDispose(() => _cancelToken.cancel());
  }

  final Ref ref;

  final _cancelToken = CancelToken();

  RestClient get restClientAuthorized =>
      ref.read(restClientProvider(authorized: true));

  Future<void> accept(Notification notification) async {
    await restClientAuthorized.acceptNotification(
      id: notification.id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> clearAll() async {
    await restClientAuthorized.clearAllNotifications(cancelToken: _cancelToken);
  }

  Future<void> decline(Notification notification) async {
    await restClientAuthorized.declineNotification(
      id: notification.id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> delete(Notification notification) async {
    await restClientAuthorized.deleteNotification(
      id: notification.id,
      cancelToken: _cancelToken,
    );
  }
}
