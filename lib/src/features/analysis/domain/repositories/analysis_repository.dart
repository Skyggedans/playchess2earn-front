import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

abstract interface class AnalysisRepository {
  Future<GameAnalysis> getAnalysis(String gameId, int round);

  Future<GameNarrative> getNarrative(String gameId, int round, String lang);
}
