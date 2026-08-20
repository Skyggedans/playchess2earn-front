import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';

class FetchNotificationsPageUseCase {
  const FetchNotificationsPageUseCase({required this._repository});

  final NotificationsRepository _repository;

  Future<IList<Notification>> call({required int page, required int size}) =>
      _repository.fetchPage(page: page, size: size);
}
