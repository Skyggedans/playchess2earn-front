import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

abstract interface class AnalysisRepository {
  Future<GameAnalysis> getAnalysis(String gameId, int round);
}
