import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';

import 'chat_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ChatMessageModel, ChatMessage>(
    fields: [Field("createdAt", ignore: true)],
  ),
  MapType<ChatMessage, ChatMessageModel>(),
], converters: _chatConverters)
class ChatMapper extends $ChatMapper {}

ChatMessage chatMessageModelToChatMessage(ChatMessageModel source) =>
    ChatMapper().convert<ChatMessageModel, ChatMessage>(source);

ChatMessageModel chatMessageToChatMessageModel(ChatMessage source) =>
    ChatMapper().convert<ChatMessage, ChatMessageModel>(source);

const _chatConverters = [
  ...coreConverters,
  TypeConverter<ChatMessageModelType, ChatMessageType>(
    chatMessageModelTypeToChatMessageType,
  ),
  TypeConverter<ChatMessageType, ChatMessageModelType>(
    chatMessageTypeToChatMessageModelType,
  ),
];

ChatMessageType chatMessageModelTypeToChatMessageType(
  ChatMessageModelType source,
) => switch (source) {
  .IN_GAME => .inGame,
  .PRIVATE => .private,
  .SYSTEM => .system,
};

ChatMessageModelType chatMessageTypeToChatMessageModelType(
  ChatMessageType source,
) => switch (source) {
  .inGame => .IN_GAME,
  .private => .PRIVATE,
  .system => .SYSTEM,
};
