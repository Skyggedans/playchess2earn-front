import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetModeratorStatusUseCase {
  const GetModeratorStatusUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<TribunalModeratorStatus> call() => _repository.getModeratorStatus();
}
