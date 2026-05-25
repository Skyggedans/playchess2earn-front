import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

/// Public adapter for features consuming realtime game-state messages.
GameState decodeRealtimeGameState(Map<String, dynamic> json) {
  return stompGameStateModelToGameState(StompGameStateModel.fromJson(json));
}
