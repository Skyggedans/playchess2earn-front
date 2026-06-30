import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';

class WatchChatMessagesUseCase {
  const WatchChatMessagesUseCase({required this._repository});

  final ChatRepository _repository;

  Stream<IList<ChatMessage>> call() => _repository.watchMessages();
}
