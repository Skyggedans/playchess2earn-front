import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';

abstract interface class ChatRepository {
  void send(String content, {String? replyToId});

  /// The history snapshot fetched over REST on (re)load. Empty for chats
  /// without a REST backing (e.g. private chat).
  Future<IList<ChatMessage>> fetchHistory();

  Stream<IList<ChatMessage>> watchMessages();
}
