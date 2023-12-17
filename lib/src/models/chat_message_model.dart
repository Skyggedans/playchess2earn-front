import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_message_model.freezed.dart';
part 'chat_message_model.g.dart';

Map<String, dynamic> serializeChatMessageModel(ChatMessageModel value) =>
    value.toJson();

ChatMessageModel deserializeChatMessageModel(Map<String, dynamic> json) =>
    ChatMessageModel.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
)
class ChatMessageModel with _$ChatMessageModel {
  const factory ChatMessageModel({
    required String username,
    required String message,
  }) = _ChatMessageModel;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageModelFromJson(json);
}
