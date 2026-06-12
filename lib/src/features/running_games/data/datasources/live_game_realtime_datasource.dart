import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/realtime_game_state_adapter.dart';

/// Streams the state of a single game from its public per-game topic
/// (`/topic/game/{id}`) — used to keep a live preview card realtime between
/// the periodic top-games snapshots.
class LiveGameRealtimeDataSource {
  LiveGameRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<GameState> watch() {
    return _channel.stream.map(
      (data) => decodeRealtimeGameState(Map<String, dynamic>.from(data as Map)),
    );
  }
}
