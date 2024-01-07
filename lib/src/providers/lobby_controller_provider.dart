import 'package:collection/collection.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/types/types.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'lobby_controller_provider.g.dart';

@riverpod
class LobbyController extends _$LobbyController {
  LobbyRepository get _lobbyRepo => ref.read(lobbyRepositoryProvider);

  Future<void> createGame(Game game) async {
    // final newGame = await _lobbyRepo.createGame(game);

    final previousState = await future;

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      final newGame = await _lobbyRepo.createGame(game);

      return [
        ...previousState,
        newGame,
      ].lock;
    });
  }

  Future<void> acceptGame(String id) async {
    final previousState = await future;

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      await _lobbyRepo.acceptGame(id);

      final existingGame =
          previousState.firstWhereOrNull((game) => game.id == id);

      if (existingGame == null) {
        return previousState;
      }

      final retained = previousState.retainWhere((game) => game.id != id);

      return [
        ...retained,
        existingGame.copyWith(
          status: GameStatus.accepted,
        ),
      ].lock;
    });
  }

  Future<void> cancelGame(String id) async {
    final previousState = await future;

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      await _lobbyRepo.acceptGame(id);

      final existingGame = previousState.firstWhereOrNull(
        (game) => game.id == id,
      );

      if (existingGame == null) {
        return previousState;
      }

      final retained = previousState.retainWhere(
        (game) => game.id != id,
      );

      return [
        ...retained,
        existingGame.copyWith(
          status: GameStatus.canceled,
        ),
      ].lock;
    });
  }

  @override
  Stream<IList<Game>> build() {
    final lobbyRepo = ref.watch(lobbyRepositoryProvider);

    final allGames = Stream.fromFuture(
      lobbyRepo.getGamesByStatus(GameStatus.waiting),
    );

    return allGames.followedBy(lobbyRepo.gameUpdates.asyncMap(
      (update) async {
        final previousState = await future;

        final retained = previousState.retainWhere(
          (game) => game.id != update.id,
        );

        return [
          ...retained,
          update,
        ].lock;
      },
    ));
  }
}
