import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class FetchUnreadNotificationsCountUseCase {
  const FetchUnreadNotificationsCountUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<int> call() => _repository.fetchUnreadCount();
}
