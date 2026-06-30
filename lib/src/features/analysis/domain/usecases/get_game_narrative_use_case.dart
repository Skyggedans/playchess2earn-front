import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/analysis_repository.dart';

class GetGameNarrativeUseCase {
  const GetGameNarrativeUseCase({required this._repository});

  final AnalysisRepository _repository;

  Future<GameNarrative> call({
    required String gameId,
    required int round,
    required String lang,
  }) => _repository.getNarrative(gameId, round, lang);
}
