import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';

class UnlockAnalysisUseCase {
  const UnlockAnalysisUseCase({required this._repository});

  final AnalysisRepository _repository;

  /// Spends a credit on [round] of [gameId] when it needs one: to unlock it,
  /// or for more questions once its own are used. Free otherwise.
  Future<AnalysisUnlock> call({required String gameId, required int round}) =>
      _repository.unlock(gameId, round);
}
