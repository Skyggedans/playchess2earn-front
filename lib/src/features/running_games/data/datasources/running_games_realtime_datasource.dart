import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/realtime_game_state_adapter.dart';

class RunningGamesRealtimeDataSource {
  RunningGamesRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<IList<GameState>> watch() {
    return _channel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(decodeRealtimeGameState).toList().lock;
    });
  }
}
