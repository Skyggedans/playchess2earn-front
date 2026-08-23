import 'dart:async';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/watch/data/api/watch_api.dart';
import 'package:playchess2earn/src/features/watch/data/repositories/watch_repository_impl.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_highlights.dart';
import 'package:playchess2earn/src/features/watch/domain/repositories/watch_repository.dart';
import 'package:playchess2earn/src/features/watch/domain/usecases/get_watch_highlights_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// How often the rail catches up. The backend caches it for a minute, so
/// asking much more often buys nothing but requests.
const _railRefresh = Duration(seconds: 60);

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
  final timer = Timer(_railRefresh, ref.invalidateSelf);

  ref.onDispose(timer.cancel);

  return ref.read(getWatchHighlightsUseCaseProvider).call();
}
