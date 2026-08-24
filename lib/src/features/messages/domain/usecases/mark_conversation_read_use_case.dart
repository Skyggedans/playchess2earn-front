import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

class MarkConversationReadUseCase {
  const MarkConversationReadUseCase({required this._repository});

  final MessagesRepository _repository;

  Future<void> call({required int conversationId}) =>
      _repository.markRead(conversationId: conversationId);
}
