import 'package:playchess2earn/src/core/router/providers/router.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lobby.g.dart';

const pageSize = 16;

@riverpod
Raw<Stream<Game>> lobbyUpdates(Ref ref) {
  return ref.watch(lobbyRepositoryProvider).watchUpdates();
}

@riverpod
Raw<Stream<Game>> lobbyFilteredUpdates(Ref ref, String topic) {
  return ref.watch(lobbyRepositoryProvider).watchFilteredUpdates(topic);
}

@riverpod
class LobbyController extends _$LobbyController {
  LobbyRepository get _lobbyRepo => ref.read(lobbyRepositoryProvider);

  Future<Game> acceptGame(String id) async {
    final game = await _lobbyRepo.acceptGame(id);

    ref.read(routerProvider).go('/$id');

    return game;
  }

  Future<void> cancelGame(String id) async {
    await _lobbyRepo.cancelGame(id);
  }

  Future<Game> createGame(Game game) async {
    return await _lobbyRepo.createGame(game);
  }

  Future<void> firstPage() async {
    final previousState = await future;

    if (previousState.page.number == 0) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => _lobbyRepo.getGames(
        status: .waiting,
        pageNumber: 0,
        pageSize: pageSize,
        sorting: previousState.page.sorting,
      ),
    );
  }

  Future<void> lastPage() async {
    final previousState = await future;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _lobbyRepo.getGames(
        status: .waiting,
        pageNumber: previousState.page.totalPages - 1,
        pageSize: pageSize,
        sorting: previousState.page.sorting,
      ),
    );
  }

  Future<void> nextPage() async {
    final previousState = await future;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _lobbyRepo.getGames(
        status: .waiting,
        pageNumber: previousState.page.number + 1,
        pageSize: pageSize,
        sorting: previousState.page.sorting,
      ),
    );
  }

  Future<void> prevPage() async {
    final previousState = await future;

    if (previousState.page.number == 0) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _lobbyRepo.getGames(
        status: .waiting,
        pageNumber: previousState.page.number - 1,
        pageSize: pageSize,
        sorting: previousState.page.sorting,
      ),
    );
  }

  Future<void> sortBy(LobbySorting? sorting) async {
    final previousState = await future;

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _lobbyRepo.getGames(
        status: .waiting,
        pageNumber: previousState.page.number,
        pageSize: pageSize,
        sorting: sorting,
      ),
    );
  }

  @override
  Future<Lobby> build() async {
    ref.watch(lobbyRepositoryProvider);

    return await _lobbyRepo.getGames(
      status: .waiting,
      pageNumber: 0,
      pageSize: pageSize,
    );
  }
}

@riverpod
Stream<Lobby> lobby(Ref ref) async* {
  final lobby = await ref.watch(lobbyControllerProvider.future);

  yield lobby;

  // Keep the filtered-updates STOMP subscription alive — the backend uses it
  // to broadcast new games, including ones created by the current user.
  ref.watch(lobbyFilteredUpdatesProvider(lobby.filteredTopic));

  final lobbyUpdates = ref.watch(lobbyUpdatesProvider);
  final mergeUpdate = ref.read(mergeLobbyUpdateUseCaseProvider);
  var previousState = lobby;

  await for (final update in lobbyUpdates) {
    final merged = mergeUpdate(
      previous: previousState,
      update: update,
      pageSize: pageSize,
    );

    if (merged == null) continue;

    previousState = merged;

    yield merged;
  }

  // await for (final (filteredUpdate, update)
  //     in lobbyFilteredUpdates.combineLatest(
  //         lobbyUpdates, (filteredUpdate, update) => (filteredUpdate, update))) {
  //   if (previousState.page.content.length < pageSize) {
  //     final state = previousState.copyWith(
  //       page: previousState.page.copyWith(
  //         content: [
  //           ...previousState.page.content,
  //           filteredUpdate,
  //         ].lock,
  //       ),
  //     );

  //     previousState = state;

  //     yield state;
  //   } else {
  //     final retained = previousState.page.content.retainWhere(
  //       (game) => game.id != filteredUpdate.id,
  //     );

  //     if (retained.length < previousState.page.content.length) {
  //       final state = previousState.copyWith(
  //           page: previousState.page.copyWith(
  //         content: [
  //           ...retained,
  //           filteredUpdate,
  //         ].lock,
  //       ));

  //       previousState = state;

  //       yield state;
  //     }
  //   }
  // }
}
