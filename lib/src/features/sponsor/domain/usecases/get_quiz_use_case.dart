import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// The quiz as a player is served it — never with the answer key.
class GetQuizUseCase {
  const GetQuizUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<QuizAttempt> call(int missionId) => _repository.quiz(missionId);
}
