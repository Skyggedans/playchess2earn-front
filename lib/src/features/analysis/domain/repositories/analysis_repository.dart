import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

abstract interface class AnalysisRepository {
  Future<GameAnalysis> getAnalysis(String gameId, int round);

  Future<GameNarrative> getNarrative(String gameId, int round, String lang);

  Future<AnalysisUnlock> getUnlock(String gameId, int round);

  /// Spends a credit on the round when it needs one; throws
  /// [AnalysisUnlockException] when the server refuses.
  Future<AnalysisUnlock> unlock(String gameId, int round);
}
