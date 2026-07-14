import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class CastVoteUseCase {
  const CastVoteUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<void> call({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  }) => _repository.castVote(
    caseId: caseId,
    choice: choice,
    rationale: rationale,
  );
}
