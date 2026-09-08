import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/players/data/models/players_presence.dart';

/// The catalog's presence ticker. One batch of changes per tick, not a list of
/// rows to render.
class PlayersPresenceRealtimeDataSource {
  PlayersPresenceRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<PlayersPresenceModel> watch() {
    return _channel.stream.map((data) {
      return PlayersPresenceModel.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
    });
  }
}
