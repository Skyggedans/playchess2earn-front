import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

class GetUnreadMessagesCountUseCase {
  const GetUnreadMessagesCountUseCase({required this._repository});

  final MessagesRepository _repository;

  Future<int> call() => _repository.getUnreadCount();
}
