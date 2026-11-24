import 'package:collection/collection.dart';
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
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_lobby_game_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_lobby_games_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/get_outgoing_challenges_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/set_lobby_commission_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_filtered_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/watch_lobby_updates_use_case.dart';
import 'package:playchess2earn/src/features/notifications/integration/actions_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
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
///
/// Public channels: the lobby topics are open to anonymous SUBSCRIBE, and a
/// guest has no authorized socket to hear them on (EG-826).
@riverpod
LobbyUpdatesRepository lobbyUpdatesRepository(Ref ref) =>
    LobbyUpdatesRepositoryImpl(
      updatesDataSource: LobbyRealtimeDataSource(
        ref.watch(publicStompChannelProvider('/topic/lobby')),
      ),
      filteredUpdatesDataSource: (topic) =>
          LobbyRealtimeDataSource(ref.watch(publicStompChannelProvider(topic))),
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

/// Watched, not read: the read runs on the data source's cancel token, and a
/// repository nothing listens to would be disposed mid-request and cancel it.
@riverpod
GetOutgoingChallengesUseCase getOutgoingChallengesUseCase(Ref ref) =>
    GetOutgoingChallengesUseCase(
      repository: ref.watch(lobbyRepositoryProvider),
    );

/// Watched, not read: `getGameById` runs on the data source's cancel token, so
/// a repository nothing listens to would be disposed mid-request and cancel it.
@riverpod
GetLobbyGameUseCase getLobbyGameUseCase(Ref ref) =>
    GetLobbyGameUseCase(repository: ref.watch(lobbyRepositoryProvider));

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
  ///
  /// [screenCapable] is the declaration for a recorded challenge; null for an
  /// unrecorded one.
  Future<Game> accept(Game challenge, {bool? screenCapable}) async {
    try {
      final game = await ref
          .read(acceptLobbyGameUseCaseProvider)
          .call(id: challenge.id, screenCapable: screenCapable);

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

/// The signed-in user's own challenges still waiting for an answer, newest
/// first (EG-800) — the lobby's "Waiting for an answer" list and the players
/// board's "Sent" mark.
///
/// A challenge used to vanish for its sender the moment it was sent: the
/// answer came only as a bell notification, and nothing listed it or offered
/// to take it back. Kept fresh by a successful send (the lobby adapter), by
/// the accept and decline notifications (the notifications feature), and by
/// being read again whenever a screen showing it mounts.
///
/// Empty for a guest, who has sent nothing and whose request would be a 401.
@riverpod
class OutgoingChallengesController extends _$OutgoingChallengesController {
  /// Withdraws [challenge]: cancels the underlying lobby game, refunding the
  /// stake held for it. On failure the list refetches — the usual cause is a
  /// challenge answered while the list showed it.
  Future<void> cancel(Game challenge) async {
    try {
      await ref.read(cancelLobbyGameUseCaseProvider).call(id: challenge.id);

      _remove(challenge.id);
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
    final isSignedIn = await ref.watch(
      currentUserProvider.selectAsync((user) => user != null),
    );

    if (!isSignedIn) return const <Game>[];

    return await ref.watch(getOutgoingChallengesUseCaseProvider).call();
  }
}

/// The viewer's waiting challenge to [nickname], or null when there is none —
/// what turns the players board's Challenge into "Sent".
@riverpod
Game? outgoingChallengeTo(Ref ref, String nickname) => ref
    .watch(outgoingChallengesControllerProvider)
    .value
    ?.firstWhereOrNull((game) => game.nicknameToChallenge == nickname);

@riverpod
class LobbyController extends _$LobbyController {
  /// Seats the caller in the waiting game [id] and returns the started game.
  ///
  /// The row leaves the waiting list, so every position below it shifts and the
  /// lobby is one game shorter. Neither number is on this controller's state,
  /// which is why the two side reads have to be told.
  ///
  /// [screenCapable] is the joiner's declaration for a recorded game; null for
  /// an unrecorded one.
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    final game = await ref
        .read(acceptLobbyGameUseCaseProvider)
        .call(id: id, screenCapable: screenCapable);

    _invalidateSideReads();

    return game;
  }

  /// The two reads that describe the whole waiting list rather than this page.
  ///
  /// They ride the controller's own lifecycle for everything it refetches, but
  /// accepting and cancelling change the list without changing this state.
  ///
  /// Told through [LobbyListRevision], not `ref.invalidate`: both reads watch
  /// this controller, and riverpod refuses (in a debug build) to let a provider
  /// invalidate one of its own dependents — it throws a
  /// `CircularDependencyError` after the server has already seated you, so the
  /// board never left the lobby for the game you had just joined.
  void _invalidateSideReads() {
    ref.read(lobbyListRevisionProvider.notifier).bump();
  }

  /// Raises the waiting game [id]'s priority bid by [amount] and lands on the
  /// page the game moved to, returning it.
  ///
  /// The refetch is not belt-and-braces. The backend's commission endpoint
  /// broadcasts only on the filtered topic, never on `/topic/lobby`, so no
  /// realtime frame reaches [lobbyProvider]; and even if one did, the merge
  /// appends to the end of the page and would not restore the
  /// commission-descending order the boost just changed. Only a refetch shows
  /// the game's new place.
  ///
  /// Page zero, always. Every tier aims at the top three, `LobbyRepository`
  /// orders every variant of the query by commission descending before any
  /// `sort=`, and a boosted game therefore lands in the first page of whatever
  /// filter still contains it. Refetching the page you happened to be on
  /// reloaded page three and dropped the row you had just paid to move.
  Future<Game> boost(String id, double amount) async {
    final previousState = await future;

    final game = await ref
        .read(setLobbyCommissionUseCaseProvider)
        .call(id: id, amount: amount);

    state = await AsyncValue.guard(
      () => _fetch(pageNumber: 0, sorting: previousState.page.sorting),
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

/// How many of the top rows a boost needs in hand: the highest place any tier
/// aims at is #1, and the cheapest aims at #3.
const _topRowCount = 3;

/// Counts the changes to the waiting list that no board refetch reported — an
/// accept, a cancel.
///
/// [lobbyTopRows] and [myWaitingGame] describe the whole list, so they watch
/// this beside [LobbyController]: the controller bumps it where it used to
/// invalidate them, which riverpod does not allow a provider to do to its own
/// dependents.
@riverpod
class LobbyListRevision extends _$LobbyListRevision {
  @override
  int build() => 0;

  void bump() => state++;
}

/// How many games are waiting in the whole lobby, every filter aside — the
/// denominator of "#5 of 45".
///
/// Read off [lobbyTopRows], so it follows that read's refetches: asked right
/// after a game is posted it waits for the count that includes it.
@riverpod
Future<int> lobbyWaitingTotal(Ref ref) async =>
    (await ref.watch(lobbyTopRowsProvider.future)).page.totalElements;

/// The real top of the waiting list — positions 1 to [_topRowCount] — with no
/// filter and no ordering of its own.
///
/// `LobbyRepository.filter` hard-orders `ORDER BY l.commission desc` before any
/// `sort=` is appended, so page 0 of an unfiltered read *is* the top places by
/// construction. That is what a boost has to outbid, and it is why this cannot
/// be read off the board: the board shows one filtered page, and pricing #1
/// from page three quoted nothing at all.
///
/// Its `totalElements` is also the only honest denominator for "#20 of N" — the
/// board's total counts the filtered set while a row's position is global, so
/// the strip read "#20 of 6" whenever a chip was on.
@riverpod
Future<Lobby> lobbyTopRows(Ref ref) {
  // Watched, not read: this must not be the only thing holding the shared
  // datasource up, or its cancel token goes down mid-flight with it.
  ref.watch(lobbyRepositoryProvider);

  // Re-runs whenever the board refetches — a boost, a sort, a page — which is
  // often enough for a number that moves when somebody bids. Deliberately not
  // on every realtime frame: that is a request per move in a busy lobby.
  ref
    ..watch(lobbyControllerProvider)
    ..watch(lobbyListRevisionProvider);

  return ref
      .read(getLobbyGamesUseCaseProvider)
      .call(status: .waiting, pageNumber: 0, pageSize: _topRowCount);
}

/// How many of the viewer's own waiting games the strip list will show.
///
/// There is no server-side limit on how many a player may post — each one
/// holds its own escrowed stake — and this read used to ask for a single row,
/// so a second game had no strip and no way to be boosted. Five is where a
/// column of strips stops being a lobby; a player holding more than that sees
/// the five bidding highest.
const _myWaitingGamesCap = 5;

/// The viewer's own waiting games, wherever they sit in the list.
///
/// `owner: '@me'` is resolved to the caller's nickname server-side, and each
/// row comes back carrying its global position. Without this the your-position
/// strip was derived from the page on screen, so a game at #20 lost its strip —
/// and its boost button — the moment you were not looking at page two.
///
/// Empty for a viewer who has no game waiting, and for an anonymous one: the
/// backend passes `@me` through as a literal nickname, which matches nobody.
@riverpod
Future<Lobby> myWaitingGame(Ref ref) {
  ref
    ..watch(lobbyRepositoryProvider)
    ..watch(lobbyControllerProvider)
    ..watch(lobbyListRevisionProvider);

  return ref
      .read(getLobbyGamesUseCaseProvider)
      .call(
        status: .waiting,
        owner: '@me',
        pageNumber: 0,
        pageSize: _myWaitingGamesCap,
      );
}

/// The id of the viewer's own waiting game, the moment somebody takes it.
///
/// Posting a game leaves the player in the lobby, so the board has to come to
/// them: the first-move deadline starts when the game is accepted and runs for
/// thirty seconds, which is no time at all to notice a notification and find
/// your way to the board. The backend broadcasts every transition of a public
/// game on `/topic/lobby`, and the accept is the one that takes the row off the
/// waiting list.
///
/// Matched by creator nickname rather than by the id the create flow just
/// returned: a game posted before a reload is no less yours. A game the viewer
/// accepts themselves carries somebody else's nickname and is left alone — the
/// join that opened it already navigates.
@riverpod
Stream<String> myGameStarted(Ref ref) async* {
  final me = ref.watch(currentUserProvider).value?.nickname;

  if (me == null) return;

  await for (final update in ref.watch(lobbyUpdatesProvider)) {
    final creator = update.creator?.nickname ?? update.creatorNickname;

    if (update.status == .accepted && creator == me) {
      yield update.id;
    }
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
