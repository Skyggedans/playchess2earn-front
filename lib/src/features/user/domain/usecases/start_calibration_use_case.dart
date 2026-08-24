import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class StartCalibrationUseCase {
  const StartCalibrationUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<CalibrationSession> call() => _repository.startCalibration();
}
