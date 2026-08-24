import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class RetireAsModeratorUseCase {
  const RetireAsModeratorUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<ModeratorBond> call() => _repository.retireAsModerator();
}
