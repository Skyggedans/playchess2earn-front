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
import 'package:playchess2earn/src/features/lobby/domain/usecases/accept_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/cancel_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/create_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_lobby_games_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_filtered_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

const pageSize = 16;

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
AcceptLobbyGameUseCase acceptLobbyGameUseCase(Ref ref) =>
    AcceptLobbyGameUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
CancelLobbyGameUseCase cancelLobbyGameUseCase(Ref ref) =>
    CancelLobbyGameUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
CreateLobbyGameUseCase createLobbyGameUseCase(Ref ref) =>
    CreateLobbyGameUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
GetLobbyGamesUseCase getLobbyGamesUseCase(Ref ref) =>
    GetLobbyGamesUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
WatchLobbyUpdatesUseCase watchLobbyUpdatesUseCase(Ref ref) =>
    WatchLobbyUpdatesUseCase(repository: ref.watch(lobbyRepositoryProvider));

@riverpod
WatchFilteredLobbyUpdatesUseCase watchFilteredLobbyUpdatesUseCase(Ref ref) =>
    WatchFilteredLobbyUpdatesUseCase(
      repository: ref.watch(lobbyRepositoryProvider),
    );

@riverpod
Raw<Stream<Game>> lobbyUpdates(Ref ref) {
  return ref.watch(watchLobbyUpdatesUseCaseProvider).call();
}

@riverpod
Raw<Stream<Game>> lobbyFilteredUpdates(Ref ref, String topic) {
  return ref.watch(watchFilteredLobbyUpdatesUseCaseProvider).call(topic: topic);
}

@riverpod
class LobbyController extends _$LobbyController {
  Future<Game> acceptGame(String id) async {
    return await ref.read(acceptLobbyGameUseCaseProvider).call(id: id);
  }

  Future<void> cancelGame(String id) async {
    await ref.read(cancelLobbyGameUseCaseProvider).call(id: id);
  }

  Future<void> firstPage() async {
    final previousState = await future;

    if (previousState.page.number == 0) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(getLobbyGamesUseCaseProvider).call(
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
      () => ref.read(getLobbyGamesUseCaseProvider).call(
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
      () => ref.read(getLobbyGamesUseCaseProvider).call(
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
      () => ref.read(getLobbyGamesUseCaseProvider).call(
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
      () => ref.read(getLobbyGamesUseCaseProvider).call(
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

    return await ref.read(getLobbyGamesUseCaseProvider).call(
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
