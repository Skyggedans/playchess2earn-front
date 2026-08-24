import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

class GetConversationsUseCase {
  const GetConversationsUseCase({required this._repository});

  final MessagesRepository _repository;

  Future<List<ConversationSummary>> call() => _repository.getConversations();
}
