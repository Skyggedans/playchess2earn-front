import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';

class SpectatorsRealtimeDataSource {
  SpectatorsRealtimeDataSource(this._channel);

  /// Subscribing to the spectators topic both registers this spectator's presence
  /// on the backend and streams the live list back.
  final StompClientChannel _channel;

  Stream<IList<SpectatorModel>> watch() {
    return _channel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(SpectatorModel.fromJson).toList().lock;
    });
  }
}
