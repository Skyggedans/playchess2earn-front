// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/data/mappers/chat_mapper.dart';

part 'chat.freezed.dart';
part 'chat.g.dart';

ChatMessageModel deserializeChatMessageModel(Map<String, dynamic> json) =>
    ChatMessageModel.fromJson(json);

enum ChatMessageModelType { PRIVATE, IN_GAME, SYSTEM }

@Freezed(copyWith: false, equal: false)
abstract class ChatMessageModel with _$ChatMessageModel {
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
