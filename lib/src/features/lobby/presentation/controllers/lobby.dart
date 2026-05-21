import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/core/router/providers/router.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lobby.g.dart';

const pageSize = 16;

@riverpod
LobbyRepository lobbyRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return LobbyRepositoryImpl(
    remoteDataSource: LobbyRemoteDataSource(
      ref.read(restClientProvider(authorized: true)),
      cancelToken: cancelToken,
    ),
    updatesDataSource: LobbyRealtimeDataSource(ref.watch(lobbyChannelProvider)),
    filteredUpdatesDataSource: (topic) =>
        LobbyRealtimeDataSource(ref.watch(lobbyFilterChannelProvider(topic))),
    runningGamesDataSource: (userId) =>
        LobbyRealtimeDataSource(ref.watch(runningGamesChannelProvider(userId))),
  );
}

@riverpod
Future<Game> gameById(Ref ref, String gameId) async {
  final lobbyRepo = ref.watch(lobbyRepositoryProvider);

  return await lobbyRepo.getGameById(gameId);
}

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
    final previousState = await state;

    if (previousState.page.number == 0) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: 0,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> lastPage() async {
    final previousState = await state;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.totalPages - 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> nextPage() async {
    final previousState = await state;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number + 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> prevPage() async {
    final previousState = await state;

    if (previousState.page.number == 0) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number - 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> sortBy(LobbySorting? sorting) async {
    final previousState = await state;

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number,
      pageSize: pageSize,
      sorting: sorting,
    );
  }

  @override
  Raw<Future<Lobby>> build() async {
    ref.watch(lobbyRepositoryProvider);

    return await _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: 0,
      pageSize: pageSize,
    );
  }
}

@riverpod
Stream<Lobby> lobby(Ref ref) async* {
  final lobby = await ref.watch(lobbyControllerProvider);

  yield lobby;

  final lobbyFilteredUpdates = ref.watch(
    lobbyFilteredUpdatesProvider(lobby.filteredTopic),
  );
  final lobbyUpdates = ref.watch(lobbyUpdatesProvider);
  var previousState = lobby;

  await for (final update in lobbyUpdates) {
    if (previousState.page.content.length < pageSize) {
      final state = previousState.copyWith(
        page: previousState.page.copyWith(
          content: [...previousState.page.content, update].lock,
        ),
      );

      previousState = state;

      yield state;
    } else {
      final retained = previousState.page.content.retainWhere(
        (game) => game.id != update.id,
      );

      if (retained.length < previousState.page.content.length) {
        final state = previousState.copyWith(
          page: previousState.page.copyWith(
            content: [...retained, update].lock,
          ),
        );

        previousState = state;

        yield state;
      }
    }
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
