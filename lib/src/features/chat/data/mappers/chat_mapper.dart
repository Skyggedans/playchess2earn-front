import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_quote.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/user_adapter.dart';

import 'chat_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ChatMessageModel, ChatMessage>(),
  MapType<ChatQuoteModel, ChatQuote>(),
], converters: _chatConverters)
class ChatMapper extends $ChatMapper {}

ChatMessage chatMessageModelToChatMessage(ChatMessageModel source) =>
    ChatMapper().convert<ChatMessageModel, ChatMessage>(source);

const _chatConverters = [
  ...coreConverters,
  TypeConverter<StompUserModel, User>(decodeRealtimeUser),
  TypeConverter<ChatMessageModelType, ChatMessageType>(
    chatMessageModelTypeToChatMessageType,
  ),
];

ChatMessageType chatMessageModelTypeToChatMessageType(
  ChatMessageModelType source,
) => switch (source) {
  .IN_GAME => .inGame,
  .PRIVATE => .private,
  .SPECTATOR => .spectator,
  .SYSTEM => .system,
  .TOURNAMENT => .tournament,
};
