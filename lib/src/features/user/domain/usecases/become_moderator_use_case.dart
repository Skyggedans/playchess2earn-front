import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class BecomeModeratorUseCase {
  const BecomeModeratorUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<TribunalModeratorStatus> call() => _repository.becomeModerator();
}
