import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/appeal_attachment_mapper.dart';
import 'package:playchess2earn/src/features/user/data/mappers/fair_play_dossier_mapper.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/errors/appeal_exception.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class TribunalRepositoryImpl implements TribunalRepository {
  TribunalRepositoryImpl({required this._api});

  final TribunalApi _api;

  @override
  Future<List<TribunalCase>> getOpenCases() async {
    final models = await _api.getOpenCases();

    return models.map(tribunalCaseModelToEntity).toList();
  }

  @override
  Future<TribunalArchivePage> getArchive({
    DateTime? from,
    String? after,
    int? size,
  }) async {
    final page = await _api.getArchive(
      from: from?.millisecondsSinceEpoch,
      after: after,
      size: size,
    );

    return TribunalArchivePage(
      items: page.items.map(tribunalResolvedCaseModelToEntity).toList(),
      hasMore: page.hasMore,
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<TribunalResolvedCase> getArchivedCase({required int caseId}) async {
    final model = await _api.getArchivedCase(caseId: caseId);

    return tribunalResolvedCaseModelToEntity(model);
  }

  @override
  Future<int> getOpenCaseCount() => _api.getOpenCaseCount();

  @override
  Future<TribunalModeratorStatus> getModeratorStatus() async {
    final model = await _api.getModeratorStatus();

    return tribunalModeratorStatusModelToEntity(model);
  }

  @override
  Future<void> castVote({
    required int caseId,
    required VoteChoice choice,
    required String rationale,
  }) => _api.castVote(
    caseId: caseId,
    request: CastVoteRequestModel(
      choice: voteChoiceToModel(choice),
      rationale: rationale,
    ),
  );

  @override
  Future<TribunalModeratorStatus> becomeModerator() async {
    final model = await _api.becomeModerator();

    return tribunalModeratorStatusModelToEntity(model);
  }

  @override
  Future<AppealState> getAppealState({required int caseId}) async {
    final model = await _api.getAppealState(caseId: caseId);

    return appealStateModelToEntity(model);
  }

  @override
  Future<AppealState> submitAppeal({
    required int caseId,
    required String statement,
  }) async {
    try {
      final model = await _api.submitAppeal(
        caseId: caseId,
        request: AppealRequestModel(statement: statement),
      );

      return appealStateModelToEntity(model);
    } on DioException catch (error) {
      if (_isNoReviewers(error)) throw AppealNoReviewersException(error);

      rethrow;
    }
  }

  @override
  Future<AppealState?> getMyAppeal() async {
    final model = await _api.getMyAppeal();

    return model == null ? null : appealStateModelToEntity(model);
  }

  @override
  Future<AppealAttachments> getAppealAttachments({
    required int appealCaseId,
  }) async => appealAttachmentsModelToEntity(
    await _api.getAppealAttachments(appealCaseId: appealCaseId),
  );

  @override
  Future<AppealAttachment> uploadAppealAttachment({
    required int appealCaseId,
    required AppealEvidenceFile file,
    void Function(double sent)? onProgress,
  }) async {
    final model = await _api.uploadAppealAttachment(
      appealCaseId: appealCaseId,
      file: MultipartFile.fromBytes(
        file.bytes,
        filename: file.name,
        // Stated rather than left to the extension: the server checks the
        // declared type against the bytes, and a wrong claim is refused.
        contentType: MediaType.parse(file.contentType),
      ),
      onSendProgress: switch (onProgress) {
        final report? => (sent, total) {
          if (total > 0) report((sent / total).clamp(0, 1).toDouble());
        },
        null => null,
      },
    );

    return appealAttachmentModelToEntity(model);
  }

  @override
  Future<FairPlayDossier> getCaseDossier({required int caseId}) async {
    final model = await _api.getCaseDossier(caseId: caseId);

    return fairPlayDossierModelToEntity(model);
  }

  @override
  Future<CalibrationState?> getCalibrationState() async {
    final model = await _api.getCalibrationState();

    return model == null ? null : calibrationStateModelToEntity(model);
  }

  @override
  Future<CalibrationSession> startCalibration() async {
    try {
      return calibrationSessionModelToEntity(await _api.startCalibration());
    } on DioException catch (error) {
      // The one 503 that means "later", not "no" — the Tribunal has not decided
      // enough cases unanimously to set a paper. Nothing is spent.
      if (_hasCode(error, _noCalibrationCasesCode)) {
        throw const CalibrationNoCasesException();
      }

      rethrow;
    }
  }

  @override
  Future<CalibrationResult> submitCalibration({
    required int sessionId,
    required Map<int, VoteChoice> answers,
  }) async {
    try {
      final model = await _api.submitCalibration(
        sessionId: sessionId,
        request: SubmitCalibrationRequestModel(
          answers: answers.entries
              .map(
                (entry) => CalibrationAnswerRequestModel(
                  position: entry.key,
                  choice: voteChoiceToModel(entry.value),
                ),
              )
              .toList(),
        ),
      );

      return calibrationResultModelToEntity(model);
    } on DioException catch (error) {
      // A lapsed sitting is not an error — the server scores it zero and
      // answers with a result. The 409 is the other case: this paper was
      // already submitted, so there is nothing left to retry.
      if (error.response?.statusCode == 409) {
        throw const CalibrationSittingClosedException();
      }

      rethrow;
    }
  }

  @override
  Future<ModeratorBond> postBond() async {
    try {
      return moderatorBondModelToEntity(await _api.postBond());
    } on DioException catch (error) {
      if (_hasCode(error, _bondInsufficientFundsCode)) {
        throw const BondInsufficientFundsException();
      }

      rethrow;
    }
  }

  @override
  Future<ModeratorBond> retireAsModerator() async =>
      moderatorBondModelToEntity(await _api.retireAsModerator());

  /// The server's machine-readable reason, which the client switches on — the
  /// message is human copy and is free to change.
  bool _hasCode(DioException error, String code) {
    final data = error.response?.data;

    return data is Map<String, dynamic> && data['error'] == code;
  }

  /// The one 503 that means "later", not "no": the server could not seat a
  /// panel of reviewers independent of the original verdict. The appeal window
  /// is untouched, so this must never read as the appeal having been spent.
  bool _isNoReviewers(DioException error) {
    if (error.response?.statusCode != 503) return false;

    final data = error.response?.data;

    return data is Map<String, dynamic> && data['error'] == _noReviewersCode;
  }
}

const _noReviewersCode = 'APPEAL_NO_REVIEWERS';
const _noCalibrationCasesCode = 'CALIBRATION_NO_CASES';
const _bondInsufficientFundsCode = 'BOND_INSUFFICIENT_FUNDS';
