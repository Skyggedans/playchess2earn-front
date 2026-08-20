import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class MarkAllNotificationsReadUseCase {
  const MarkAllNotificationsReadUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<void> call() => _repository.markAllRead();
}
