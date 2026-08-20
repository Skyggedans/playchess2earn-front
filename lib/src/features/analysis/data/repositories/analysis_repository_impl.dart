import 'package:playchess2earn/src/features/analysis/data/datasources/analysis_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_analysis_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/game_narrative_mapper.dart';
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
}
