import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class GetPendingQuizzesUseCase {
  const GetPendingQuizzesUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<List<SponsorQuiz>> call() => _repository.pendingQuizzes();
}
