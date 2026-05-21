import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';

class NotificationsRealtimeDataSource {
  NotificationsRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<IList<StompNotificationModel>> watchNotifications() {
    return _channel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(StompNotificationModel.fromJson).toList().lock;
    });
  }
}
