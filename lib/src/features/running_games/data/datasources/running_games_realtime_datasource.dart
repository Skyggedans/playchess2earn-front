import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';

class RunningGamesRealtimeDataSource {
  RunningGamesRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<IList<StompGameStateModel>> watch() {
    return _channel.stream.map((data) {
      return List<Map<String, dynamic>>.from(
        data as List,
      ).map(StompGameStateModel.fromJson).toList().lock;
    });
  }
}
