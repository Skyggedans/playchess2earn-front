import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class ApproveQuizUseCase {
  const ApproveQuizUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<void> call(int missionId) => _repository.approveQuiz(missionId);
}
