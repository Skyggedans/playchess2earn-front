import 'dart:convert';

import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

class GameRealtimeDataSource {
  GameRealtimeDataSource({
    required StompClientChannel moveChannel,
    required StompClientChannel stateChannel,
  }) : _moveChannel = moveChannel,
       _stateChannel = stateChannel;

  final StompClientChannel _moveChannel;
  final StompClientChannel _stateChannel;

  void sendInteraction({
    required String destination,
    required StompGameInteractionModel interaction,
  }) {
    _stateChannel.sink.add((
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

  Stream<StompGameStateModel> watchState() {
    return _stateChannel.stream.map((data) {
      return StompGameStateModel.fromJson(data as Map<String, dynamic>);
    });
  }
}
