import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';

part 'chat_message.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required ChatMessageType type,
    DateTime? createdAt,
    String? content,
    User? fromUser,
    User? toUser,
    Game? lobbyGame,
    bool? read,
  }) = _ChatMessage;
}
