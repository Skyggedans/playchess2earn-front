import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/analysis_credits_repository.dart';

class GetAnalysisCreditsUseCase {
  const GetAnalysisCreditsUseCase({required this._repository});

  final AnalysisCreditsRepository _repository;

  Future<AnalysisCredits> call() => _repository.getCredits();
}
