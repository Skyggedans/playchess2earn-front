import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

class ChatRealtimeDataSource {
  ChatRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  void send({required String destination, required ChatMessageModel message}) {
    _channel.sink.add((
      destination,
      body: jsonEncode(message.toJson()),
      binaryBody: null,
      headers: null,
    ));
  }

  Stream<IList<ChatMessageModel>> watchMessages() {
    return _channel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(ChatMessageModel.fromJson).toList().lock;
    });
  }
}
