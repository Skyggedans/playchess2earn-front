import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

class GameRealtimeDataSource {
  GameRealtimeDataSource(this._stateChannel);

  final StompClientChannel _stateChannel;

  Stream<StompGameStateModel> watchState() {
    return _stateChannel.stream.map((data) {
      return StompGameStateModel.fromJson(data as Map<String, dynamic>);
    });
  }
}
