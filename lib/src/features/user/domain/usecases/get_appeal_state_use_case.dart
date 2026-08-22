import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// The appeal window on one case — whether it is open, why it is shut, and
/// where a filed appeal stands. Backs the appeal screen and the lockout page's
/// call to action, which reads the same state to decide between "Submit an
/// appeal" and "Appeal status".
class GetAppealStateUseCase {
  const GetAppealStateUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<AppealState> call({required int caseId}) =>
      _repository.getAppealState(caseId: caseId);
}
