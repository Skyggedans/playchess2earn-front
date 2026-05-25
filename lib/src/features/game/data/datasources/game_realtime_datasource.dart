import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/realtime_game_state_adapter.dart';

class GameRealtimeDataSource {
  GameRealtimeDataSource(this._stateChannel);

  final StompClientChannel _stateChannel;

  Stream<GameState> watchState() {
    return _stateChannel.stream.map((data) {
      return decodeRealtimeGameState(data as Map<String, dynamic>);
    });
  }
}
