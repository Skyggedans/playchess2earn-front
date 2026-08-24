import 'dart:async';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/players/data/api/players_api.dart';
import 'package:playchess2earn/src/features/players/data/repositories/players_repository_impl.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_density.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/domain/usecases/get_players_stats_use_case.dart';
import 'package:playchess2earn/src/features/players/domain/usecases/get_players_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

const playersPageSize = 12;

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
  PlayersSort build() => PlayersSort.rating;

  void select(PlayersSort sorting) => state = sorting;
}

/// The left-rail filter selection. keepAlive so it survives the controller's
/// page-0 reload; every change reloads the leaderboard from the first page.
@Riverpod(keepAlive: true)
class PlayersFilterSelection extends _$PlayersFilterSelection {
  @override
  PlayerFilter build() => const PlayerFilter();

  void update(PlayerFilter filter) => state = filter;

  void reset() => state = const PlayerFilter();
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

  Future<Players> _load(int pageNumber) => ref
      .read(getPlayersUseCaseProvider)
      .call(
        pageNumber: pageNumber,
        pageSize: playersPageSize,
        sorting: ref.read(playersSortSelectionProvider),
        filter: ref.read(playersFilterSelectionProvider),
        category: ref.read(playersCategorySelectionProvider),
      );

  @override
  Future<Players> build() {
    // A sort, filter or category change rebuilds the controller, resetting to page 0.
    ref.watch(playersSortSelectionProvider);
    ref.watch(playersFilterSelectionProvider);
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
    ref.watch(playersControllerProvider);

    return null;
  }

  void select(Player player) => state = player;

  void clear() => state = null;

  /// Selects [player], or clears the panel if it is already the open one.
  void toggle(Player player) => state = state?.id == player.id ? null : player;
}
