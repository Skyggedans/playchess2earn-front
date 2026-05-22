import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/converters.dart';

import 'chat_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<ChatMessageModel, ChatMessage>(
    fields: [Field("createdAt", ignore: true)],
  ),
  MapType<ChatMessage, ChatMessageModel>(),
], converters: featureConverters)
class ChatMapper extends $ChatMapper {}
