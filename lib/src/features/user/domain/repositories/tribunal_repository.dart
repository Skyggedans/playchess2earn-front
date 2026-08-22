import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/errors/appeal_exception.dart';

abstract interface class TribunalRepository {
  Future<List<TribunalCase>> getOpenCases();

  Future<List<TribunalResolvedCase>> getArchive();

  Future<TribunalResolvedCase> getArchivedCase({required int caseId});

  Future<int> getOpenCaseCount();

  Future<TribunalModeratorStatus> getModeratorStatus();

  Future<void> castVote({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  });

  Future<TribunalModeratorStatus> becomeModerator();

  /// The appeal window on [caseId] — and, once one is filed, where it stands.
  Future<AppealState> getAppealState({required int caseId});

  /// File the one appeal [caseId] gets. Returns the state the appeal lands in.
  ///
  /// Throws [AppealNoReviewersException] when the server cannot seat a fresh
  /// panel right now — a refusal to retry, not a refusal to appeal.
  Future<AppealState> submitAppeal({
    required int caseId,
    required String statement,
  });

  /// The viewer's own most recent appeal, or null if they have never filed one.
  Future<AppealState?> getMyAppeal();
}
