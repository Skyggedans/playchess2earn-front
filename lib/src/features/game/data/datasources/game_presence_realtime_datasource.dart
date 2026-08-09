import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/game_presence.dart';

class GamePresenceRealtimeDataSource {
  GamePresenceRealtimeDataSource(this._presenceChannel);

  final StompClientChannel _presenceChannel;

  Stream<GamePresenceModel> watch() {
    return _presenceChannel.stream.map((data) {
      return GamePresenceModel.fromJson(data as Map<String, dynamic>);
    });
  }
}
