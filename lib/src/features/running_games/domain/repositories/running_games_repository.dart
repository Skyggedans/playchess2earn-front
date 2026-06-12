import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

abstract interface class RunningGamesRepository {
  Stream<IList<GameState>> watch(int userId);

  /// The public top-running-games snapshot (anonymous-friendly).
  Stream<IList<GameState>> watchLive();

  /// Realtime state of a single public game.
  Stream<GameState> watchLiveGame(String gameId);
}
