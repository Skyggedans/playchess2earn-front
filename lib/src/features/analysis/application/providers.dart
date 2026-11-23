import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/streaming_dio.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/coach_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/repositories/analysis_repository_impl.dart';
import 'package:playchess2earn/src/features/analysis/data/repositories/coach_repository_impl.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/ask_coach_use_case.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_game_analysis_use_case.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_analysis_unlock_use_case.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_game_narrative_use_case.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/unlock_analysis_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// On the authorized client since EG-807: the recap is served only to a
/// signed-in viewer who unlocked the round, so it has to know who asks. A
/// guest's request carries no token and reads `LOCKED`.
@riverpod
AnalysisRepository analysisRepository(Ref ref, String gameId) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return AnalysisRepositoryImpl(
    remoteDataSource: AnalysisRemoteDataSource(
      AnalysisApi(ref.watch(authorizedDioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
  );
}

@riverpod
GetGameAnalysisUseCase getGameAnalysisUseCase(Ref ref, String gameId) {
  return GetGameAnalysisUseCase(
    repository: ref.watch(analysisRepositoryProvider(gameId)),
  );
}

/// Post-game analysis feed for a specific round. The deeper engine pass runs
/// server-side, so the first fetch usually returns `pending`; we re-poll until
/// it resolves to `ready` or `failed`, then stop. Only meaningful once the round
/// is finished.
@riverpod
class GameAnalysisFeed extends _$GameAnalysisFeed {
  static const _pollInterval = Duration(seconds: 2);

  @override
  Stream<GameAnalysis> build(String gameId, int round) async* {
    final getAnalysis = ref.watch(getGameAnalysisUseCaseProvider(gameId));
    var disposed = false;

    ref.onDispose(() => disposed = true);

    while (!disposed) {
      final analysis = await getAnalysis(gameId, round);

      yield analysis;

      if (analysis.status != GameAnalysisStatus.pending) {
        break;
      }

      await Future<void>.delayed(_pollInterval);
    }
  }
}

@riverpod
GetGameNarrativeUseCase getGameNarrativeUseCase(Ref ref, String gameId) {
  return GetGameNarrativeUseCase(
    repository: ref.watch(analysisRepositoryProvider(gameId)),
  );
}

/// The AI recap of a finished round, written in [lang] (a language tag), as
/// the coach card shows it (EG-795). The server writes it once and keeps it,
/// so the first read can take a while; `pending` means the engine analysis it
/// is written from is not done yet, and it is asked again until it is.
@riverpod
Stream<GameNarrative> gameNarrativeFeed(
  Ref ref,
  String gameId,
  int round,
  String lang,
) async* {
  const pollInterval = Duration(seconds: 3);

  final getNarrative = ref.watch(getGameNarrativeUseCaseProvider(gameId));
  var isDisposed = false;

  ref.onDispose(() => isDisposed = true);

  while (!isDisposed) {
    final narrative = await getNarrative(
      gameId: gameId,
      round: round,
      lang: lang,
    );

    yield narrative;

    if (narrative.status != .pending) break;

    await Future<void>.delayed(pollInterval);
  }
}

@riverpod
GetAnalysisUnlockUseCase getAnalysisUnlockUseCase(Ref ref, String gameId) {
  return GetAnalysisUnlockUseCase(
    repository: ref.watch(analysisRepositoryProvider(gameId)),
  );
}

@riverpod
UnlockAnalysisUseCase unlockAnalysisUseCase(Ref ref, String gameId) {
  return UnlockAnalysisUseCase(
    repository: ref.watch(analysisRepositoryProvider(gameId)),
  );
}

/// The coach answers signed-in players only, so it rides the authorized
/// client — through the streaming copy of it, for the answer to appear as it
/// is written on the web too.
@riverpod
CoachRepository coachRepository(Ref ref, String gameId) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return CoachRepositoryImpl(
    remoteDataSource: CoachRemoteDataSource(
      streamingDio(ref.watch(authorizedDioProvider)),
      baseUrl: AppConfig.baseurl,
      cancelToken: cancelToken,
    ),
  );
}

@riverpod
AskCoachUseCase askCoachUseCase(Ref ref, String gameId) {
  return AskCoachUseCase(
    repository: ref.watch(coachRepositoryProvider(gameId)),
  );
}

/// Whether the local evaluation is being shown.
///
/// A provider rather than widget state for the same reason the board flip is
/// one: the switch is in the engine panel and the bar is beside the board, two
/// sibling subtrees with no shared ancestor, and the responsive layout swaps
/// them out from under any local state anyway.
///
/// Only reachable after the game — during play the bar is hidden outright, so
/// that there is nothing here for a player to switch back ON mid-game.
@riverpod
class EngineShown extends _$EngineShown {
  @override
  bool build(String gameId) => true;

  void toggle() => state = !state;
}
