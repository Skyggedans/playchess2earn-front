import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/messages/data/models/messages.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';

import 'messages_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ConversationModel, Conversation>(),
  MapType<ConversationSummaryModel, ConversationSummary>(
    fields: [Field('lastMessageAt', custom: MessagesMapper.lastMessageAt)],
  ),
], converters: _messagesConverters)
class MessagesMapper extends $MessagesMapper {
  /// Null survives as null: a thread opened from a profile and never written
  /// in has no last message, and the epoch would sort it to the bottom of the
  /// inbox as though it were ancient rather than new.
  static DateTime? lastMessageAt(ConversationSummaryModel model) {
    final at = model.lastMessageAt;

    if (at == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(at);
  }
}

const _messagesConverters = [
  TypeConverter<StompUserModel, User>(decodeRealtimeUser),
];

Conversation conversationModelToEntity(ConversationModel source) =>
    MessagesMapper().convert<ConversationModel, Conversation>(source);

ConversationSummary conversationSummaryModelToEntity(
  ConversationSummaryModel source,
) => MessagesMapper().convert<ConversationSummaryModel, ConversationSummary>(
  source,
);
