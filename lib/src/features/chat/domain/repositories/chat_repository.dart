import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';

abstract interface class ChatRepository {
  void send(String content);

  Stream<IList<ChatMessage>> watchMessages();
}
