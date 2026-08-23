import 'dart:async';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/watch/data/api/watch_api.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/watch/data/repositories/watch_repository_impl.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';
import 'package:playchess2earn/src/features/watch/domain/usecases/get_live_games_use_case.dart';
import 'package:playchess2earn/src/features/watch/domain/usecases/get_watch_highlights_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// How often the rail catches up. The backend caches it for a minute, so
/// asking much more often buys nothing but requests.
const _railRefresh = Duration(seconds: 60);

/// How often a filtered grid re-asks which boards match. Which boards there are
/// changes slowly; what they look like is kept fresh by the live snapshot the
/// page overlays on top.
const _gridRefresh = Duration(seconds: 20);

@riverpod
WatchRepository watchRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return WatchRepositoryImpl(
    // Plain dio, not the authorized one: the hub is public, and a guest must
    // not be dragged through the token-refresh interceptor to read a rail.
    api: WatchApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    cancelToken: cancelToken,
  );
}

@riverpod
GetWatchHighlightsUseCase getWatchHighlightsUseCase(Ref ref) =>
    GetWatchHighlightsUseCase(repository: ref.read(watchRepositoryProvider));

/// The hub's side rail, refreshed while the page is open.
@riverpod
Future<WatchHighlights> watchHighlights(Ref ref) {
  // Watched, not read: the repository owns a CancelToken it cancels on dispose,
  // and a repository nobody is listening to is disposed the moment it has been
  // handed over — cancelling the very request it was created for.
  ref.watch(watchRepositoryProvider);

  final timer = Timer(_railRefresh, ref.invalidateSelf);

  ref.onDispose(timer.cancel);

  return ref.read(getWatchHighlightsUseCaseProvider).call();
}

@riverpod
GetLiveGamesUseCase getLiveGamesUseCase(Ref ref) =>
    GetLiveGamesUseCase(repository: ref.read(watchRepositoryProvider));

/// A server-filtered page of live boards.
///
/// Only reached for a non-default query — see [WatchQuery.isDefault]. Keyed on
/// the query, so changing a chip is a new provider and the previous page stays
/// on screen while the next one loads.
@riverpod
Future<List<GameState>> watchLiveGames(Ref ref, WatchQuery query) {
  // Keeps the repository — and its CancelToken — alive for the request's own
  // lifetime; see [watchHighlights].
  ref.watch(watchRepositoryProvider);

  final timer = Timer(_gridRefresh, ref.invalidateSelf);

  ref.onDispose(timer.cancel);

  return ref.read(getLiveGamesUseCaseProvider).call(query);
}
