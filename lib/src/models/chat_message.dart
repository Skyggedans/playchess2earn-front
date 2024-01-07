import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_message.freezed.dart';
part 'chat_message.g.dart';

Map<String, dynamic> serializeChatMessage(ChatMessage value) => value.toJson();

ChatMessage deserializeChatMessage(Map<String, dynamic> json) =>
    ChatMessage.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
)
class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required String username,
    required String message,
  }) = _ChatMessage;

  factory ChatMessage.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageFromJson(json);
}
