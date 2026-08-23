import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/running_games/data/mappers/watch_pulse_mapper.dart';
import 'package:playchess2earn/src/features/running_games/data/models/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';

/// The masthead frame that rides alongside the live-games snapshot. One object
/// per tick, not a list.
class WatchPulseRealtimeDataSource {
  WatchPulseRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<WatchPulse> watch() {
    return _channel.stream.map((data) {
      return watchPulseModelToWatchPulse(
        WatchPulseModel.fromJson(Map<String, dynamic>.from(data as Map)),
      );
    });
  }
}
