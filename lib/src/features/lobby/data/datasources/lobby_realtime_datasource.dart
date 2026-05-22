import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';

class LobbyRealtimeDataSource {
  LobbyRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<StompGameModel> watchUpdates() {
    return _channel.stream.map((data) {
      return StompGameModel.fromJson(data as Map<String, dynamic>);
    });
  }
}
