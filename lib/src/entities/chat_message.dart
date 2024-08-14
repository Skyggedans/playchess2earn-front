import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

part 'chat_message.freezed.dart';

@Freezed(
  toJson: false,
  fromJson: false,
)
class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required int id,
    required ChatMessageType type,
    required DateTime createdAt,
    String? content,
    User? fromUser,
    User? toUser,
    Game? lobbyGame,
    bool? read,
  }) = _ChatMessage;
}
