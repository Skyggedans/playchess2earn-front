import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'conversation.freezed.dart';

/// One 1:1 thread.
@Freezed(fromJson: false, toJson: false)
abstract class Conversation with _$Conversation {
  const factory Conversation({
    required int id,
    User? otherUser,
    required String roomKey,
  }) = _Conversation;
}

/// One row of the inbox.
@Freezed(fromJson: false, toJson: false)
abstract class ConversationSummary with _$ConversationSummary {
  const factory ConversationSummary({
    required int id,
    User? otherUser,

    /// Null on a thread nobody has written in yet — which is a real state,
    /// because opening one from a profile creates it before a word is typed.
    DateTime? lastMessageAt,
    String? lastMessagePreview,
    required int unreadCount,
  }) = _ConversationSummary;
}
