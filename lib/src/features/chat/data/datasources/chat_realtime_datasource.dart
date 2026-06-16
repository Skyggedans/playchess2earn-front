import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

class ChatRealtimeDataSource {
  ChatRealtimeDataSource({
    required StompClientChannel subscribeChannel,
    required StompClientChannel sendChannel,
  }) : _subscribeChannel = subscribeChannel,
       _sendChannel = sendChannel;

  /// Reads the room over a (possibly anonymous) channel — a game's chat topic
  /// is public, so spectators who aren't signed in still see live messages.
  final StompClientChannel _subscribeChannel;

  /// Sends over the authorized channel — posting always requires a signed-in
  /// user.
  final StompClientChannel _sendChannel;

  void send({
    required String destination,
    required SendChatMessageModel message,
  }) {
    _sendChannel.sink.add((
      destination,
      body: jsonEncode(message.toJson()),
      binaryBody: null,
      headers: null,
    ));
  }

  Stream<IList<ChatMessageModel>> watchMessages() {
    return _subscribeChannel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(ChatMessageModel.fromJson).toList().lock;
    });
  }
}
