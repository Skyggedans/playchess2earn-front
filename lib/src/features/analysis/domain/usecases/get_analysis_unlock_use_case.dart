import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';

class GetAnalysisUnlockUseCase {
  const GetAnalysisUnlockUseCase({required this._repository});

  final AnalysisRepository _repository;

  Future<AnalysisUnlock> call({required String gameId, required int round}) =>
      _repository.getUnlock(gameId, round);
}
