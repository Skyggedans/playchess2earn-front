import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/repositories/analysis_repository_impl.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_game_analysis_use_case.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_game_narrative_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
AnalysisRepository analysisRepository(Ref ref, String gameId) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return AnalysisRepositoryImpl(
    remoteDataSource: AnalysisRemoteDataSource(
      AnalysisApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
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

/// AI narrative recap for a finished round, fetched on demand when the user
/// opens the recap dialog. The server generates it once (slow — Gemini) and
/// caches it, so subsequent opens resolve immediately. [lang] is the ISO
/// language code the recap should be written in.
@riverpod
GetGameNarrativeUseCase getGameNarrativeUseCase(Ref ref, String gameId) {
  return GetGameNarrativeUseCase(
    repository: ref.watch(analysisRepositoryProvider(gameId)),
  );
}

@riverpod
Future<GameNarrative> gameNarrative(
  Ref ref,
  String gameId,
  int round,
  String lang,
) => ref
    .watch(getGameNarrativeUseCaseProvider(gameId))
    .call(gameId: gameId, round: round, lang: lang);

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
