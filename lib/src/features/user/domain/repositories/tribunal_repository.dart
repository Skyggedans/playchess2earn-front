import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/errors/appeal_exception.dart';

abstract interface class TribunalRepository {
  Future<List<TribunalCase>> getOpenCases();

  /// One page of the public verdict archive, newest first.
  ///
  /// [from] windows it; [after] is a cursor a previous page issued. Both
  /// optional, because a request with neither is the first page.
  Future<TribunalArchivePage> getArchive({
    DateTime? from,
    String? after,
    int? size,
  });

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

  /// The files attached to the appeal [appealCaseId] — the APPEAL's own case
  /// id, [AppealState.appealCaseId]. The appellant's own, or 403.
  Future<AppealAttachments> getAppealAttachments({required int appealCaseId});

  /// Attaches one file to the caller's open appeal [appealCaseId].
  ///
  /// [onProgress] is told the share of the file sent so far, 0 to 1.
  Future<AppealAttachment> uploadAppealAttachment({
    required int appealCaseId,
    required AppealEvidenceFile file,
    void Function(double sent)? onProgress,
  });

  /// The detector's working behind [caseId].
  ///
  /// Moderator-only, and panel-only while the case is open. Throws on 403/404
  /// rather than returning null, because the two are different answers the
  /// screen has to tell apart: "not for you" and "we measured nothing".
  Future<FairPlayDossier> getCaseDossier({required int caseId});

  /// Where the caller stands on the calibration test, or null if never sat.
  Future<CalibrationState?> getCalibrationState();

  /// Start a sitting, or resume the one already in flight.
  ///
  /// Throws [CalibrationNoCasesException] when the Tribunal has not decided
  /// enough cases unanimously to draw a paper from — transient, nothing spent.
  Future<CalibrationSession> startCalibration();

  Future<CalibrationResult> submitCalibration({
    required int sessionId,
    required Map<int, VoteChoice> answers,
  });

  Future<ModeratorBond> postBond();

  /// Drop the role and settle the bond.
  Future<ModeratorBond> retireAsModerator();
}

/// The Tribunal cannot draw a calibration paper right now.
///
/// Transient and nothing is spent — the screen says "try again later", never
/// "you cannot moderate". Its own type for the same reason
/// [AppealNoReviewersException] has one.
class CalibrationNoCasesException implements Exception {
  const CalibrationNoCasesException();
}

/// The balance does not cover the bond.
class BondInsufficientFundsException implements Exception {
  const BondInsufficientFundsException();
}

/// The sitting was already closed before these answers arrived.
///
/// Its own type because it is the one submit failure where retrying cannot
/// help: the paper is spent, and telling the candidate their answers are
/// "still here" would be a lie.
class CalibrationSittingClosedException implements Exception {
  const CalibrationSittingClosedException();
}
