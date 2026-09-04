import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_updates_repository_impl.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_updates_repository.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/accept_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/cancel_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/create_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_incoming_challenges_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_lobby_games_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/set_lobby_commission_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_filtered_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/notifications/integration/actions_adapter.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

const pageSize = 16;

/// The lobby's chosen ordering, kept for the session so paging and refetching
/// do not silently reset it.
///
/// It starts at [LobbySorting.newest] rather than null: with no `sort=` the
/// backend falls back to commission alone, which leaves every unboosted game —
/// nearly all of them — in an order nothing promises. The pill would then be
/// naming an ordering that is not happening.
@Riverpod(keepAlive: true)
class LobbySortingSelection extends _$LobbySortingSelection {
  @override
  LobbySorting? build() => .newest;

  void select(LobbySorting? sorting) {
    state = sorting;
  }
}

/// What the lobby is currently being asked to show.
///
/// keepAlive for the same reason the sorting is: a filter the viewer set has to
/// survive paging and a refetch, and losing it silently would put back the rows
/// they had just excluded.
@Riverpod(keepAlive: true)
class LobbyFilterSelection extends _$LobbyFilterSelection {
  @override
  LobbyFilter build() => const LobbyFilter();

  void select(LobbyFilter filter) {
    state = filter;
  }

  /// The chip row's own question, leaving the rest of the sheet alone.
  void selectVariant(GameVariant? variant) {
    state = state.copyWith(variant: variant);
  }

  void selectSpeed(GameSpeedClass? speed) {
    state = state.copyWith(speed: speed);
  }

  void clear() {
    state = const LobbyFilter();
  }
}

/// Owns the REST [CancelToken] and depends only on the (stable) authorized Dio —
/// deliberately NOT on the STOMP channel. A websocket reconnect must not tear
/// this down, otherwise its `onDispose` would cancel the in-flight lobby GET
/// (surfacing as a spurious "request cancelled" + retry). It is disposed — and
/// so cancels pending reads — only when the lobby REST consumers are all gone,
/// i.e. when the user actually leaves the lobby.
@riverpod
LobbyRemoteDataSource lobbyRemoteDataSource(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return LobbyRemoteDataSource(
    LobbyApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
    cancelToken: cancelToken,
  );
}

@riverpod
LobbyRepository lobbyRepository(Ref ref) => LobbyRepositoryImpl(
  remoteDataSource: ref.watch(lobbyRemoteDataSourceProvider),
);

/// Realtime half: watches the STOMP channels, so it rebuilds on reconnect and
/// its consumers re-subscribe to the fresh channel. Kept apart from
/// [lobbyRepositoryProvider] so that churn stays on the realtime path only.
@riverpod
LobbyUpdatesRepository lobbyUpdatesRepository(Ref ref) =>
    LobbyUpdatesRepositoryImpl(
      updatesDataSource: LobbyRealtimeDataSource(
        ref.watch(authorizedStompChannelProvider('/topic/lobby')),
      ),
      filteredUpdatesDataSource: (topic) => LobbyRealtimeDataSource(
        ref.watch(authorizedStompChannelProvider(topic)),
      ),
    );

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
GetIncomingChallengesUseCase getIncomingChallengesUseCase(Ref ref) =>
    GetIncomingChallengesUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
GetLobbyGamesUseCase getLobbyGamesUseCase(Ref ref) =>
    GetLobbyGamesUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
SetLobbyCommissionUseCase setLobbyCommissionUseCase(Ref ref) =>
    SetLobbyCommissionUseCase(repository: ref.read(lobbyRepositoryProvider));

@riverpod
WatchLobbyUpdatesUseCase watchLobbyUpdatesUseCase(Ref ref) =>
    WatchLobbyUpdatesUseCase(
      repository: ref.watch(lobbyUpdatesRepositoryProvider),
    );

@riverpod
WatchFilteredLobbyUpdatesUseCase watchFilteredLobbyUpdatesUseCase(Ref ref) =>
    WatchFilteredLobbyUpdatesUseCase(
      repository: ref.watch(lobbyUpdatesRepositoryProvider),
    );

@riverpod
Raw<Stream<Game>> lobbyUpdates(Ref ref) {
  return ref.watch(watchLobbyUpdatesUseCaseProvider).call();
}

@riverpod
Raw<Stream<Game>> lobbyFilteredUpdates(Ref ref, String topic) {
  return ref.watch(watchFilteredLobbyUpdatesUseCaseProvider).call(topic: topic);
}

/// The signed-in user's pending incoming challenges, driving the profile's
/// "Upcoming challenges" panel. Kept fresh by the notifications feature, which
/// refreshes it when challenge notifications arrive over STOMP.
@riverpod
class IncomingChallengesController extends _$IncomingChallengesController {
  /// Accept [challenge]: the backend reserves the stake, seats the caller and
  /// starts the game. Returns the accepted game so the caller can navigate to
  /// it. On failure the list refetches — the usual cause is a challenge that
  /// was cancelled while the panel showed it.
  Future<Game> accept(Game challenge) async {
    try {
      final game = await ref
          .read(acceptLobbyGameUseCaseProvider)
          .call(id: challenge.id);

      _remove(challenge.id);
      dismissChallenge(ref, challenge.id);

      return game;
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  /// Decline [challenge]: cancels the underlying lobby game, refunding the
  /// challenger's stake; the backend notifies them of the decline.
  Future<void> decline(Game challenge) async {
    try {
      await ref.read(cancelLobbyGameUseCaseProvider).call(id: challenge.id);

      _remove(challenge.id);
      dismissChallenge(ref, challenge.id);
    } catch (_) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  void _remove(String id) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(current.where((game) => game.id != id).toList());
  }

  @override
  Future<List<Game>> build() async {
    ref.watch(lobbyRepositoryProvider);

    return await ref.read(getIncomingChallengesUseCaseProvider).call();
  }
}

@riverpod
class LobbyController extends _$LobbyController {
  Future<Game> acceptGame(String id) async {
    return await ref.read(acceptLobbyGameUseCaseProvider).call(id: id);
  }

  Future<void> cancelGame(String id) async {
    await ref.read(cancelLobbyGameUseCaseProvider).call(id: id);
  }

  /// Raises the waiting game [id]'s priority bid by [amount] and refetches the
  /// current page, returning the boosted game.
  ///
  /// The refetch is not belt-and-braces. The backend's commission endpoint
  /// broadcasts only on the filtered topic, never on `/topic/lobby`, so no
  /// realtime frame reaches [lobbyProvider]; and even if one did, the merge
  /// appends to the end of the page and would not restore the
  /// commission-descending order the boost just changed. Only a refetch shows
  /// the game's new place.
  Future<Game> boost(String id, double amount) async {
    final previousState = await future;

    final game = await ref
        .read(setLobbyCommissionUseCaseProvider)
        .call(id: id, amount: amount);

    state = await AsyncValue.guard(
      () => _fetch(
        pageNumber: previousState.page.number,
        sorting: previousState.page.sorting,
      ),
    );

    return game;
  }

  Future<void> firstPage() async {
    final previousState = await future;

    if (previousState.page.number == 0) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => _fetch(pageNumber: 0, sorting: previousState.page.sorting),
    );
  }

  Future<void> lastPage() async {
    final previousState = await future;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        pageNumber: previousState.page.totalPages - 1,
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
      () => _fetch(
        pageNumber: previousState.page.number + 1,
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
      () => _fetch(
        pageNumber: previousState.page.number - 1,
        sorting: previousState.page.sorting,
      ),
    );
  }

  /// Jumps straight to [pageNumber], which is what a numbered pager is for.
  Future<void> goToPage(int pageNumber) async {
    final previousState = await future;

    if (pageNumber == previousState.page.number ||
        pageNumber < 0 ||
        pageNumber >= previousState.page.totalPages) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(pageNumber: pageNumber, sorting: previousState.page.sorting),
    );
  }

  Future<void> sortBy(LobbySorting? sorting) async {
    final previousState = await future;

    ref.read(lobbySortingSelectionProvider.notifier).select(sorting);

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(pageNumber: previousState.page.number, sorting: sorting),
    );
  }

  /// Narrows the waiting list, back to the first page.
  ///
  /// Unlike [sortBy], which keeps the page because the same rows are simply
  /// reordered, a filter changes how many rows there are — staying on page three
  /// of a result set that now has one is how a viewer ends up looking at an
  /// empty lobby that is not empty.
  Future<void> filterBy(LobbyFilter filter) async {
    ref.read(lobbyFilterSelectionProvider.notifier).select(filter);

    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
        pageNumber: 0,
        sorting: ref.read(lobbySortingSelectionProvider),
        filter: filter,
      ),
    );
  }

  /// The single way this controller asks for a page.
  ///
  /// The filter defaults to whatever is selected rather than to "none", so a
  /// paging method that forgets to pass it cannot quietly widen the result set
  /// under the viewer.
  Future<Lobby> _fetch({
    required int pageNumber,
    required LobbySorting? sorting,
    LobbyFilter? filter,
  }) => ref
      .read(getLobbyGamesUseCaseProvider)
      .call(
        status: .waiting,
        pageNumber: pageNumber,
        pageSize: pageSize,
        sorting: sorting,
        filter: filter ?? ref.read(lobbyFilterSelectionProvider),
      );

  @override
  Future<Lobby> build() async {
    ref.watch(lobbyRepositoryProvider);

    return await _fetch(
      pageNumber: 0,
      sorting: ref.read(lobbySortingSelectionProvider),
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
      filter: ref.read(lobbyFilterSelectionProvider),
    );

    if (merged == null) continue;

    previousState = merged;

    yield merged;
  }
}
