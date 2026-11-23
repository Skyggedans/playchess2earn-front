import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';
import 'package:playchess2earn/src/features/analysis/domain/usecases/get_game_narrative_use_case.dart';

/// A recap that is written at once — for a test of a finished game's page
/// that has no opinion about the Coach card on it (EG-795).
///
/// Without it the card asks the network for the recap, and the request's
/// timers outlive the test.
List<Override> quietCoachOverrides(String gameId) => [
  getGameNarrativeUseCaseProvider(gameId).overrideWithValue(
    const GetGameNarrativeUseCase(repository: _WrittenRecap()),
  ),
];

class _WrittenRecap implements AnalysisRepository {
  const _WrittenRecap();

  @override
  Future<GameAnalysis> getAnalysis(String gameId, int round) =>
      throw UnimplementedError('the analysis is the test\'s own to give');

  @override
  Future<GameNarrative> getNarrative(
    String gameId,
    int round,
    String lang,
  ) async => const GameNarrative(status: .ready, text: 'A short game.');

  @override
  Future<AnalysisUnlock> getUnlock(String gameId, int round) async =>
      const AnalysisUnlock(
        isUnlocked: true,
        questionsLeft: 10,
        creditBalance: 0,
        questionsPerCredit: 10,
      );

  @override
  Future<AnalysisUnlock> unlock(String gameId, int round) =>
      getUnlock(gameId, round);
}
