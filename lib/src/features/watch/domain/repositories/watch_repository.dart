import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';

abstract interface class WatchRepository {
  /// Today's biggest pools and biggest winners — the hub's side rail.
  Future<WatchHighlights> getHighlights();

  /// A server-filtered page of live boards, for when the filters ask for more
  /// than the live snapshot can answer.
  Future<List<GameState>> getLive(WatchQuery query);
}
