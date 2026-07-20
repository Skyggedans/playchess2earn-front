import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

/// One resolved Tribunal case from the public archive, by id. Backs the lockout
/// screen's "What happened" card — the same payload the Tribunal tab renders.
class GetArchivedCaseUseCase {
  const GetArchivedCaseUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<TribunalResolvedCase> call({required int caseId}) =>
      _repository.getArchivedCase(caseId: caseId);
}
