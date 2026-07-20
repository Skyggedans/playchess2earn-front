import 'package:playchess2earn/src/features/user/data/api/tribunal_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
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
}
