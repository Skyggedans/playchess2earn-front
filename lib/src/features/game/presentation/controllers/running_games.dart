import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/lobby/presentation/controllers/lobby.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'running_games.g.dart';

@riverpod
Stream<IList<GameState>> runningGames(Ref ref) async* {
  final authUserAsync = ref.watch(authControllerProvider);

  yield List<GameState>.empty().lock;

  switch (authUserAsync) {
    case AsyncData(value: final authUser) when authUser != null:
      {
        final lobbyRepository = ref.watch(lobbyRepositoryProvider);

        yield* lobbyRepository
            .watchRunningGames(authUser.id)
            .asyncMap(
              (runningGames) => runningGames
                  .map((gameState) {
                    final ownSide =
                        gameState.blackPlayerNickname == authUser.nickname
                        ? GameSide.black
                        : GameSide.white;

                    return gameState.copyWith(ownSide: ownSide);
                  })
                  .toList()
                  .lock,
            );
      }
    default:
      yield List<GameState>.empty().lock;
  }
}
