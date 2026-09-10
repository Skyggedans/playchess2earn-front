import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';

class SpectatorsRealtimeDataSource {
  SpectatorsRealtimeDataSource(this._channel);

  /// Subscribing to the spectators topic both registers this spectator's presence
  /// on the backend and streams the live audience back.
  final StompClientChannel _channel;

  Stream<GameAudienceModel> watch() =>
      _channel.stream.map(GameAudienceModel.fromAny);
}
