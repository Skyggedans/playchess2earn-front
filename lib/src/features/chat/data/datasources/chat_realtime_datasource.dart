import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

class ChatRealtimeDataSource {
  ChatRealtimeDataSource({
    required this._subscribeChannel,
    required this._sendChannel,
  });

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

  /// Live messages only.
  ///
  /// Swallows [StompException] deliberately. The channel multiplexes the room's
  /// messages and the server's refusals, and letting a refusal through would put
  /// the whole controller into an error state — which the timeline renders as
  /// "no messages yet". "You are posting too fast" must not wipe the
  /// conversation it was posted into.
  Stream<IList<ChatMessageModel>> watchMessages() {
    return _subscribeChannel.stream
        .where((data) => data is List)
        .map((data) {
          return List<Map<String, dynamic>>.from(
            data as List,
          ).map(ChatMessageModel.fromJson).toList().lock;
        })
        .handleError((Object _) {}, test: (error) => error is StompException);
  }
}
