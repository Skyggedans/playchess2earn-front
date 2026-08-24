import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';

abstract interface class NotificationsRepository {
  Future<void> accept(Notification notification);

  Future<void> clearAll();

  Future<void> decline(Notification notification);

  Future<void> delete(Notification notification);

  /// One page of the inbox feed, read and unread together, newest first.
  ///
  /// [watchForUser] only ever carries what is outstanding, so this is the only
  /// way a notification the user has already seen reaches the client.
  Future<IList<Notification>> fetchPage({required int page, required int size});

  /// Unread rows across the whole inbox.
  ///
  /// The loaded feed is only ever a prefix, so counting it locally caps the
  /// badge at one page — this is the only number that is right past that.
  Future<int> fetchUnreadCount();

  Future<void> markAllRead();

  Future<void> markRead(Notification notification);

  Stream<IList<Notification>> watchForUser(int userId);
}
