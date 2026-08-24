import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Saving sends an approved quiz back to the start: what a reviewer read is
/// not what would then be served.
class SaveQuizUseCase {
  const SaveQuizUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorQuiz> call(String slug, int missionId, QuizDraft draft) =>
      _repository.saveQuiz(slug, missionId, draft);
}
