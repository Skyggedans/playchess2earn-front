// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/models/chat.auto_mappr.dart';

part 'chat.freezed.dart';
part 'chat.g.dart';

ChatMessageModel deserializeChatMessageModel(Map<String, dynamic> json) =>
    ChatMessageModel.fromJson(json);

enum ChatMessageModelType {
  PRIVATE,
  IN_GAME,
  SYSTEM,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class ChatMessageModel with _$ChatMessageModel {
  const factory ChatMessageModel({
    required ChatMessageModelType type,
    required String? content,
    required String? createdAt,
  }) = _ChatMessageModel;

  const ChatMessageModel._();

  factory ChatMessageModel.fromEntity(ChatMessage entity) =>
      ChatMapper().convert(entity);

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageModelFromJson(json);

  ChatMessage toEntity() => ChatMapper().convert(this);
}

@AutoMappr(
  [
    MapType<ChatMessageModel, ChatMessage>(
      fields: [
        Field("createdAt", ignore: true),
      ],
    ),
    MapType<ChatMessage, ChatMessageModel>(),
  ],
  converters: converters,
)
class ChatMapper extends $ChatMapper {}
