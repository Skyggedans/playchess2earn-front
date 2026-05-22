import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'running_games.g.dart';

@riverpod
Stream<IList<GameState>> runningGames(Ref ref) async* {
  final authUserAsync = ref.watch(authControllerProvider);

  yield List<GameState>.empty().lock;

  switch (authUserAsync) {
    case AsyncData(value: final authUser) when authUser != null:
      yield* ref.watch(watchRunningGamesForUserUseCaseProvider).call(authUser);
    default:
      yield List<GameState>.empty().lock;
  }
}
