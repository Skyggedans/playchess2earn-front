import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/errors/appeal_exception.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// File the one appeal a case gets, with the player's written statement.
///
/// Returns the state the appeal lands in, so the caller can render the
/// in-review view from the response instead of re-fetching. Throws
/// [AppealNoReviewersException] when no fresh panel can be seated yet — a
/// "try again later", not a "no".
class SubmitAppealUseCase {
  const SubmitAppealUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<AppealState> call({required int caseId, required String statement}) =>
      _repository.submitAppeal(caseId: caseId, statement: statement);
}
