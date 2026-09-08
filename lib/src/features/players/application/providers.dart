import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/players/data/api/players_api.dart';
import 'package:playchess2earn/src/features/players/data/datasources/players_presence_realtime_datasource.dart';
import 'package:playchess2earn/src/features/players/data/mappers/players_mapper.dart';
import 'package:playchess2earn/src/features/players/data/repositories/players_repository_impl.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_density.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/domain/usecases/get_players_stats_use_case.dart';
import 'package:playchess2earn/src/features/players/domain/usecases/get_players_top_earners_use_case.dart';
import 'package:playchess2earn/src/features/players/domain/usecases/get_players_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

const playersPageSize = 12;

/// How long the search box waits after the last keystroke before asking the
/// server. Long enough that "magnus" is one request, short enough to feel live.
const playersSearchDebounce = Duration(milliseconds: 350);

@riverpod
PlayersRepository playersRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return PlayersRepositoryImpl(
    api: PlayersApi(
      ref.read(authorizedDioProvider),
      baseUrl: AppConfig.baseurl,
    ),
    cancelToken: cancelToken,
  );
}

@riverpod
GetPlayersUseCase getPlayersUseCase(Ref ref) =>
    GetPlayersUseCase(repository: ref.read(playersRepositoryProvider));

@riverpod
GetPlayersStatsUseCase getPlayersStatsUseCase(Ref ref) =>
    GetPlayersStatsUseCase(repository: ref.read(playersRepositoryProvider));

@riverpod
GetPlayersTopEarnersUseCase getPlayersTopEarnersUseCase(Ref ref) =>
    GetPlayersTopEarnersUseCase(
      repository: ref.read(playersRepositoryProvider),
    );

/// The weekly money rail.
///
/// Its own provider rather than part of the page controller: the rail does not
/// move with the filters, and refetching it every time somebody drags the rating
/// slider would be a request per drag for a list that cannot have changed.
@riverpod
Future<PlayersTopEarners> playersTopEarners(Ref ref) {
  ref.watch(playersRepositoryProvider);

  return ref.read(getPlayersTopEarnersUseCaseProvider).call();
}

/// Live presence for the catalog, folded into a map keyed by player id.
///
/// Folded rather than passed through frame by frame: the server sends only what
/// changed, so a subscriber that arrived late would otherwise be holding one
/// tick's worth of truth. The topic is public — the anonymous channel, like the
/// other live-games destinations.
@riverpod
Stream<IMap<int, PlayerPresenceUpdate>> playersPresence(Ref ref) async* {
  final source = PlayersPresenceRealtimeDataSource(
    ref.watch(stompChannelProvider('/topic/players/presence')),
  );

  var known = <int, PlayerPresenceUpdate>{}.lock;

  await for (final batch in source.watch()) {
    known = known.addAll(
      {
        for (final row in batch.changes)
          row.userId: (
            presence: playerModelPresenceToPlayerPresence(row.presence),
            gameId: row.gameId,
          ),
      }.lock,
    );

    yield known;
  }
}

/// One player's presence as the ticker reports it.
typedef PlayerPresenceUpdate = ({PlayerPresence presence, String? gameId});

/// Headline counts for the hero panel (total players, online now).
@riverpod
Future<PlayersStats> playersStats(Ref ref) {
  // Keep the repository (and its CancelToken) alive; see PlayersController.build.
  ref.watch(playersRepositoryProvider);
  // Presence registers over the STOMP session: refetch when it comes up (the
  // initial fetch races the connect and reads 0), and periodically so the
  // "online now" count stays live while the page is open.
  ref.watch(isStompConnectedProvider);

  final timer = Timer(const Duration(seconds: 60), ref.invalidateSelf);

  ref.onDispose(timer.cancel);

  return ref.read(getPlayersStatsUseCaseProvider).call();
}

/// The selected leaderboard sort. keepAlive so a change survives while the
/// controller reloads page 0.
@Riverpod(keepAlive: true)
class PlayersSortSelection extends _$PlayersSortSelection {
  @override
  PlayersSorting build() => playersDefaultSorting;

  /// The dropdown: picking a column always means "most first". Only a header
  /// click can ask for ascending.
  void select(PlayersSort key) => state = (key: key, isAscending: false);

  /// A header click: flip the column that is already active, start a new one
  /// descending.
  void toggle(PlayersSort key) => state = state.key == key
      ? (key: key, isAscending: !state.isAscending)
      : (key: key, isAscending: false);
}

/// The search box.
///
/// Kept apart from [PlayersFilterSelection] because it has two speeds: [type]
/// debounces so a word is one request rather than six, [submit] fires at once.
/// The debounce lives here rather than in a derived provider so it can be tested
/// without a widget, and so a rebuild cannot leave a timer behind.
@Riverpod(keepAlive: true)
class PlayersSearchSelection extends _$PlayersSearchSelection {
  Timer? _debounce;

  @override
  String build() {
    ref.onDispose(() => _debounce?.cancel());

    return '';
  }

  /// A keystroke. Commits [playersSearchDebounce] after the last one.
  void type(String value) {
    _debounce?.cancel();
    _debounce = Timer(playersSearchDebounce, () => state = value.trim());
  }

  /// Enter, or the clear button: commit now.
  void submit(String value) {
    _debounce?.cancel();
    state = value.trim();
  }

  void clear() => submit('');
}

/// The left-rail filter selection. keepAlive so it survives the controller's
/// page-0 reload; every change reloads the leaderboard from the first page.
@Riverpod(keepAlive: true)
class PlayersFilterSelection extends _$PlayersFilterSelection {
  @override
  PlayerFilter build() => const PlayerFilter();

  void update(PlayerFilter filter) => state = filter;

  /// Reset clears the search box too — it is one of the things the rail is
  /// resetting, even though it does not live in the rail.
  void reset() {
    ref.read(playersSearchSelectionProvider.notifier).clear();
    state = const PlayerFilter();
  }
}

/// The rating-type bar selection (All / a variant / a speed). keepAlive; every
/// change reloads the leaderboard from the first page.
@Riverpod(keepAlive: true)
class PlayersCategorySelection extends _$PlayersCategorySelection {
  @override
  PlayerCategory build() => PlayerCategory.all;

  void select(PlayerCategory category) => state = category;
}

/// Row density (comfortable / compact). Pure UI — doesn't reload the list.
@Riverpod(keepAlive: true)
class PlayersDensitySelection extends _$PlayersDensitySelection {
  @override
  PlayersDensity build() => PlayersDensity.comfortable;

  void select(PlayersDensity density) => state = density;
}

/// The current leaderboard page. Rebuilds (back to page 0) when the sort
/// changes; [nextPage] / [prevPage] step within the current sort.
@riverpod
class PlayersController extends _$PlayersController {
  Future<void> nextPage() async {
    final prev = await future;

    if (prev.page.number >= prev.page.totalPages - 1) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(prev.page.number + 1));
  }

  Future<void> prevPage() async {
    final prev = await future;

    if (prev.page.number == 0) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(prev.page.number - 1));
  }

  /// Jumps straight to a page, for the numbered strip in the pager.
  Future<void> goToPage(int pageNumber) async {
    final prev = await future;

    if (pageNumber == prev.page.number ||
        pageNumber < 0 ||
        pageNumber >= prev.page.totalPages) {
      return;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(pageNumber));
  }

  Future<Players> _load(int pageNumber) => ref
      .read(getPlayersUseCaseProvider)
      .call(
        pageNumber: pageNumber,
        pageSize: playersPageSize,
        sorting: ref.read(playersSortSelectionProvider),
        filter: ref
            .read(playersFilterSelectionProvider)
            .copyWith(search: ref.read(playersSearchSelectionProvider)),
        category: ref.read(playersCategorySelectionProvider),
      );

  /// Applies a presence frame to the page already on screen.
  ///
  /// A patch, not a refetch: the ticker exists so a dot can go gold without the
  /// list flickering, and reloading here would undo that. Unchanged frames emit
  /// nothing, so a quiet tick costs no rebuild.
  ///
  /// Driven by the page rather than subscribed to here, so that holding this
  /// controller does not by itself open a socket — the detail panel reaches it
  /// through [selectedPlayerProvider], and a panel has no business connecting.
  /// The page also refreshes the open panel afterwards; this cannot, because
  /// the selection depends on this controller and reaching back would be a
  /// cycle.
  void applyPresence(IMap<int, PlayerPresenceUpdate> updates) {
    final current = state.value;

    if (current == null) return;

    final patched = current.page.content
        .map(
          (player) => switch (updates[player.id]) {
            final update?
                when update.presence != player.presence ||
                    update.gameId != player.currentGameId =>
              player.copyWith(
                presence: update.presence,
                currentGameId: update.gameId,
              ),
            _ => player,
          },
        )
        .toIList();

    if (patched == current.page.content) return;

    state = AsyncData(
      current.copyWith(page: current.page.copyWith(content: patched)),
    );
  }

  @override
  Future<Players> build() {
    // A sort, filter, search or category change rebuilds the controller,
    // resetting to page 0.
    ref.watch(playersSortSelectionProvider);
    ref.watch(playersFilterSelectionProvider);
    ref.watch(playersSearchSelectionProvider);
    ref.watch(playersCategorySelectionProvider);
    // Refetch when the realtime session (which drives presence) comes up or
    // drops — the initial page load races the STOMP connect, so the first
    // response can show everyone (including the viewer) as offline.
    ref.watch(isStompConnectedProvider);
    // Keep the repository (and its request CancelToken) alive for this
    // controller's lifetime. Without a listener it autodisposes right after the
    // transient use-case read and cancels the in-flight GET before dio sends it
    // — the request never leaves the app and the page shows a load error.
    ref.watch(playersRepositoryProvider);

    return _load(0);
  }
}

/// Which page the board is showing, or null before the first one arrives.
///
/// A provider of its own so that a dependent rebuilds when the page *changes*
/// rather than whenever the controller emits — which it now does on every
/// presence frame.
@riverpod
int? playersPageNumber(Ref ref) =>
    ref.watch(playersControllerProvider).value?.page.number;

/// The row whose detail panel is open, or null.
///
/// Holds the whole [Player] rather than an id: everything the panel shows is
/// already on the row, so a lookup would be a second source of truth for
/// figures that are refetched together anyway. Cleared whenever the page
/// changes — the selected row is no longer on screen, and a panel describing
/// somebody who is not in the list is a ghost.
@riverpod
class SelectedPlayer extends _$SelectedPlayer {
  @override
  Player? build() {
    // The page *number*, not the whole controller state: a presence frame
    // patches rows in place without paging, and watching the state itself would
    // close the open panel every fifteen seconds.
    ref.watch(playersPageNumberProvider);

    return null;
  }

  void select(Player player) => state = player;

  void clear() => state = null;

  /// Re-reads the held row from the page after it was patched in place.
  ///
  /// The panel holds the whole row rather than an id, so without this its dot
  /// goes stale while the row behind it updates. Called by the page, not by the
  /// controller: the selection depends on the controller, and the controller
  /// reaching back would be a cycle.
  void refreshFromPage() {
    final open = state;

    if (open == null) return;

    final rows = ref.read(playersControllerProvider).value?.page.content;

    state = rows?.where((player) => player.id == open.id).firstOrNull ?? open;
  }

  /// Selects [player], or clears the panel if it is already the open one.
  void toggle(Player player) => state = state?.id == player.id ? null : player;
}
