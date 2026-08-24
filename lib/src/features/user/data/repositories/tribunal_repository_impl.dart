import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/fair_play_dossier_mapper.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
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
  Future<List<TribunalResolvedCase>> getArchive() async {
    final models = await _api.getArchive();

    return models.map(tribunalResolvedCaseModelToEntity).toList();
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
  Future<FairPlayDossier> getCaseDossier({required int caseId}) async {
    final model = await _api.getCaseDossier(caseId: caseId);

    return fairPlayDossierModelToEntity(model);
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
