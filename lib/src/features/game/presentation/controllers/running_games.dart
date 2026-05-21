import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'running_games.g.dart';

@riverpod
Stream<IList<GameState>> runningGames(Ref ref) async* {
  final authUserAsync = ref.watch(authControllerProvider);

  yield List<GameState>.empty().lock;

  switch (authUserAsync) {
    case AsyncData(value: final authUser) when authUser != null:
      {
        final runningGamesChannel = ref.watch(
          runningGamesChannelProvider(authUser.id),
        );

        yield* runningGamesChannel.stream
            .map((data) {
              final runningGames = List<Map<String, dynamic>>.from(data as List)
                  .map((gameStateJson) {
                    final gameStateModel = StompGameStateModel.fromJson(
                      gameStateJson,
                    );
                    final gameState = gameStateModel.toEntity();

                    return gameState;
                  })
                  .toList()
                  .lock;

              return runningGames;
            })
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
