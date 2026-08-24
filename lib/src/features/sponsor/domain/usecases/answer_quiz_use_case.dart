import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Graded on the server. The answers only ever travel one way.
class AnswerQuizUseCase {
  const AnswerQuizUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<QuizResult> call(int missionId, List<int> answers) =>
      _repository.answerQuiz(missionId, answers);
}
