import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class WatchLiveGamesUseCase {
  const WatchLiveGamesUseCase({required this._repository});

  final RunningGamesRepository _repository;

  Stream<IList<GameState>> call() => _repository.watchLive();
}
