import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetCalibrationStateUseCase {
  const GetCalibrationStateUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<CalibrationState?> call() => _repository.getCalibrationState();
}
