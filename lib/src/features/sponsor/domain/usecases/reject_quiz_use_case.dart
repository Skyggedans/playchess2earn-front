import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_admin_repository.dart';

class RejectQuizUseCase {
  const RejectQuizUseCase({required this._repository});

  final SponsorAdminRepository _repository;

  Future<void> call(int missionId, {String? note}) =>
      _repository.rejectQuiz(missionId, note: note);
}
