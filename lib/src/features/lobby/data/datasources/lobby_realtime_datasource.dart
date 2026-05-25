import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show StompGameModel;

class LobbyRealtimeDataSource {
  LobbyRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<StompGameModel> watchUpdates() {
    return _channel.stream.map((data) {
      return StompGameModel.fromJson(data as Map<String, dynamic>);
    });
  }
}
