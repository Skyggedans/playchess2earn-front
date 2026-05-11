import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

import 'chat.auto_mappr.dart';

@AutoMappr([
  MapType<ChatMessageModel, ChatMessage>(
    fields: [Field("createdAt", ignore: true)],
  ),
  MapType<ChatMessage, ChatMessageModel>(),
], converters: converters)
class ChatMapper extends $ChatMapper {}
