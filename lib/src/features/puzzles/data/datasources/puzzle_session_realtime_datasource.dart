import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';

/// The shared scoreboard for one session.
///
/// Carries no position: the puzzle itself only ever travels on the solver's own
/// REST response, because an opponent is subscribed to this same topic.
class PuzzleSessionRealtimeDataSource {
  const PuzzleSessionRealtimeDataSource(this._channel);

  final StompClientChannel _channel;

  Stream<PuzzleSessionStompModel> watchSession() => _channel.stream.map(
    (data) => PuzzleSessionStompModel.fromJson(data as Map<String, dynamic>),
  );
}
