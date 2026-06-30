import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class DeleteNotificationUseCase {
  const DeleteNotificationUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<void> call({required Notification notification}) =>
      _repository.delete(notification);
}
