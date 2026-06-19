import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_quote.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

part 'chat_message.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required ChatMessageType type,
    String? id,
    DateTime? createdAt,
    String? content,
    User? fromUser,
    User? toUser,
    Game? lobbyGame,
    ChatQuote? quote,
    String? systemCode,
    @Default(<String, String>{}) Map<String, String> params,
    bool? read,
  }) = _ChatMessage;
}
