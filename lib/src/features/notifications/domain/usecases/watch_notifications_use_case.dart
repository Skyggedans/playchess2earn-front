import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class WatchNotificationsUseCase {
  const WatchNotificationsUseCase({required this._repository});

  final NotificationsRepository _repository;

  Stream<IList<Notification>> call({required int userId}) =>
      _repository.watchForUser(userId);
}
