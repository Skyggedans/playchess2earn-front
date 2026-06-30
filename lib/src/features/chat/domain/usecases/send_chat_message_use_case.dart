import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';

class SendChatMessageUseCase {
  const SendChatMessageUseCase({required this._repository});

  final ChatRepository _repository;

  void call(String content, {String? replyToId}) =>
      _repository.send(content, replyToId: replyToId);
}
