import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// The viewer's own most recent appeal, whichever case it was against.
///
/// The fallback the appeal screen needs once a WON appeal has lifted the lock
/// it was appealing: the lock is where the case id normally comes from, so
/// without this the decision would vanish at the moment it took effect.
class GetMyAppealUseCase {
  const GetMyAppealUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<AppealState?> call() => _repository.getMyAppeal();
}
