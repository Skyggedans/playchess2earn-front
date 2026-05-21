import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

class WatchRunningGamesForUserUseCase {
  const WatchRunningGamesForUserUseCase({
    required LobbyRepository lobbyRepository,
  }) : _lobbyRepository = lobbyRepository;

  final LobbyRepository _lobbyRepository;

  Stream<IList<GameState>> call(User user) {
    return _lobbyRepository.watchRunningGames(user.id).map((runningGames) {
      return runningGames.map((gameState) {
        final ownSide = gameState.blackPlayerNickname == user.nickname
            ? GameSide.black
            : GameSide.white;

        return gameState.copyWith(ownSide: ownSide);
      }).toIList();
    });
  }
}
