import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/analysis_unlock_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_analysis_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_narrative_mapper.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';

class AnalysisRepositoryImpl implements AnalysisRepository {
  AnalysisRepositoryImpl({required this._remoteDataSource});

  final AnalysisRemoteDataSource _remoteDataSource;

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) async {
    return gameAnalysisModelToGameAnalysis(
      await _remoteDataSource.getAnalysis(gameId, round),
    );
  }

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async {
    return gameNarrativeModelToGameNarrative(
      await _remoteDataSource.getNarrative(gameId, round, lang),
    );
  }

  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async {
    return analysisUnlockModelToAnalysisUnlock(
      await _remoteDataSource.getUnlock(gameId, round),
    );
  }

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) async {
    try {
      return analysisUnlockModelToAnalysisUnlock(
        await _remoteDataSource.unlock(gameId, round),
      );
    } on DioException catch (error) {
      throw AnalysisUnlockException(unlockRefusalOf(error));
    }
  }

  /// The refusal a failed unlock reads as, by the server's code first.
  static AnalysisUnlockRefusal unlockRefusalOf(DioException error) {
    final data = error.response?.data;
    final code = data is Map ? data['error'] : null;

    return switch ((error.response?.statusCode, code)) {
      (_, 'ANALYSIS_NO_CREDITS') => .noCredits,
      (_, 'COACH_GAME_NOT_FINISHED') => .gameNotFinished,
      (_, 'COACH_ANALYSIS_NOT_READY') => .analysisNotReady,
      (_, 'COACH_UNAVAILABLE') || (503, _) => .unavailable,
      (401, _) => .signedOut,
      (404, _) => .notFound,
      _ => .failed,
    };
  }
}
