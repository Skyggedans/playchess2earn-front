import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

abstract interface class TribunalRepository {
  Future<List<TribunalCase>> getOpenCases();

  Future<List<TribunalResolvedCase>> getArchive();

  Future<int> getOpenCaseCount();

  Future<TribunalModeratorStatus> getModeratorStatus();

  Future<void> castVote({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  });

  Future<TribunalModeratorStatus> becomeModerator();
}
