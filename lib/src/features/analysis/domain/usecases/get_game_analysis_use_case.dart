import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';

class GetGameAnalysisUseCase {
  const GetGameAnalysisUseCase({required this._repository});

  final AnalysisRepository _repository;

  Future<GameAnalysis> call(String gameId, int round) =>
      _repository.getAnalysis(gameId, round);
}
