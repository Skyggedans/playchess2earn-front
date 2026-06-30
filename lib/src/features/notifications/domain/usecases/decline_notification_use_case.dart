import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class DeclineNotificationUseCase {
  const DeclineNotificationUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<void> call({required Notification notification}) =>
      _repository.decline(notification);
}
