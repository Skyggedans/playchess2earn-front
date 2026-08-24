import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

class OpenConversationUseCase {
  const OpenConversationUseCase({required this._repository});

  final MessagesRepository _repository;

  Future<Conversation> call({required int userId}) =>
      _repository.openConversation(userId: userId);
}
