import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class ClearAllNotificationsUseCase {
  const ClearAllNotificationsUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<void> call() => _repository.clearAll();
}
