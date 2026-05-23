import 'dart:convert';

import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

class GameCommandRealtimeDataSource {
  GameCommandRealtimeDataSource({
    required StompClientChannel interactionChannel,
    required StompClientChannel moveChannel,
  }) : _interactionChannel = interactionChannel,
       _moveChannel = moveChannel;

  final StompClientChannel _interactionChannel;
  final StompClientChannel _moveChannel;

  void sendInteraction({
    required String destination,
    required StompGameInteractionModel interaction,
  }) {
    _interactionChannel.sink.add((
      destination,
      body: jsonEncode(interaction.toJson()),
      binaryBody: null,
      headers: null,
    ));
  }

  void sendMove({required String destination, required StompMoveModel move}) {
    _moveChannel.sink.add((
      destination,
      body: jsonEncode(move.toJson()),
      binaryBody: null,
      headers: null,
    ));
  }
}
