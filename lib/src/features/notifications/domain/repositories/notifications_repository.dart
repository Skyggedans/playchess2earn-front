import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';

abstract interface class NotificationsRepository {
  Future<void> accept(Notification notification);

  Future<void> clearAll();

  Future<void> decline(Notification notification);

  Future<void> delete(Notification notification);

  Stream<IList<Notification>> watchForUser(int userId);
}
