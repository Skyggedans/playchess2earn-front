import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class WatchLiveGameUseCase {
  const WatchLiveGameUseCase({required this._repository});

  final RunningGamesRepository _repository;

  Stream<GameState> call({required String gameId}) =>
      _repository.watchLiveGame(gameId);
}
