import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

class WatchRunningGamesForUserUseCase {
  const WatchRunningGamesForUserUseCase({
    required RunningGamesRepository runningGamesRepository,
  }) : _runningGamesRepository = runningGamesRepository;

  final RunningGamesRepository _runningGamesRepository;

  Stream<IList<GameState>> call(User user) {
    return _runningGamesRepository.watch(user.id).map((runningGames) {
      return runningGames.map((gameState) {
        final ownSide = gameState.blackPlayerNickname == user.nickname
            ? GameSide.black
            : GameSide.white;

        return gameState.copyWith(ownSide: ownSide);
      }).toIList();
    });
  }
}
