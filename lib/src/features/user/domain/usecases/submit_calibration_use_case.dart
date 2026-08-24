import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class SubmitCalibrationUseCase {
  const SubmitCalibrationUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<CalibrationResult> call({
    required int sessionId,
    required Map<int, VoteChoice> answers,
  }) => _repository.submitCalibration(sessionId: sessionId, answers: answers);
}
