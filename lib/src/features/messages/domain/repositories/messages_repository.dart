import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';

abstract interface class MessagesRepository {
  Future<List<ConversationSummary>> getConversations();

  /// Find or open the thread with [userId].
  ///
  /// Throws [MessagesNotAllowedException] when the recipient's privacy setting
  /// does not admit the caller.
  Future<Conversation> openConversation({required int userId});

  Future<void> markRead({required int conversationId});

  Future<int> getUnreadCount();
}

/// The recipient does not accept messages from this sender.
///
/// One exception for every reason — policy, or messaging yourself — because
/// the screen says the same thing either way, and telling them apart would
/// disclose a stranger's privacy setting.
class MessagesNotAllowedException implements Exception {
  const MessagesNotAllowedException();
}
