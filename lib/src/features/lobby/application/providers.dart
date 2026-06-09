import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

const pageSize = 16;

@Riverpod(keepAlive: true)
class NewGameDraft extends _$NewGameDraft {
  @override
  Game build() => Game.smartDefaults();

  void update(Game game) {
    state = game;
  }

  void reset() {
    state = Game.smartDefaults();
  }
}

@Riverpod(keepAlive: true)
class LobbySortingSelection extends _$LobbySortingSelection {
  @override
  LobbySorting? build() => null;

  void select(LobbySorting? sorting) {
    state = sorting;
  }
}

@riverpod
LobbyRepository lobbyRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return LobbyRepositoryImpl(
    remoteDataSource: LobbyRemoteDataSource(
      LobbyApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
    updatesDataSource: LobbyRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider('/topic/lobby')),
    ),
    filteredUpdatesDataSource: (topic) => LobbyRealtimeDataSource(
      ref.watch(authorizedStompChannelProvider(topic)),
    ),
  );
}

@riverpod
MergeLobbyUpdateUseCase mergeLobbyUpdateUseCase(Ref ref) =>
    const MergeLobbyUpdateUseCase();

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
    return await _lobbyRepo.acceptGame(id);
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

    ref.read(lobbySortingSelectionProvider.notifier).select(sorting);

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
    final sorting = ref.read(lobbySortingSelectionProvider);

    return await _lobbyRepo.getGames(
      status: .waiting,
      pageNumber: 0,
      pageSize: pageSize,
      sorting: sorting,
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
}
