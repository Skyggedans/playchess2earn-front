import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:sprintf/sprintf.dart';

class ChatRepository {
  ChatRepository(this.ref, this.gameId);

  final String? gameId;
  final Ref ref;

  static const _gameDestination = '/app/game/%s/chat';
  static const _privateDestination = '/user/%s/chat';

  StompClientChannel get _chatChannel => ref.read(chatChannelProvider(gameId));

  void send(String content) {
    final authUser = ref.read(authControllerProvider);
    final messageModel = ChatMessageModel.fromEntity(
      ChatMessage(
        type: ChatMessageType.inGame,
        content: content,
        createdAt: DateTime.now(),
      ),
    );

    _chatChannel.sink.add((
      sprintf(gameId != null ? _gameDestination : _privateDestination, [
        gameId ?? authUser.requireValue!.id,
      ]),
      body: jsonEncode(messageModel.toJson()),
      binaryBody: null,
      headers: null,
    ));
  }
}
