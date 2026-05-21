import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

import 'chat.auto_mappr.dart';

@AutoMappr([
  MapType<ChatMessageModel, ChatMessage>(
    fields: [Field("createdAt", ignore: true)],
  ),
  MapType<ChatMessage, ChatMessageModel>(),
], converters: converters)
class ChatMapper extends $ChatMapper {}
