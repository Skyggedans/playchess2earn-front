import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';

abstract interface class ChatRepository {
  void send(String content, {String? replyToId});

  /// The history snapshot fetched over REST on (re)load. Empty for chats
  /// without a REST backing (e.g. private chat).
  Future<IList<ChatMessage>> fetchHistory();

  /// One page older than [before], oldest-first.
  ///
  /// Empty for a room with no cursor behind it: the public rooms are a fixed
  /// newest-N snapshot, and answering with the same snapshot again would be a
  /// page that never ends.
  Future<IList<ChatMessage>> fetchOlderThan(DateTime before);

  Stream<IList<ChatMessage>> watchMessages();
}
