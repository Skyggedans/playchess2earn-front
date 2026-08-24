import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetCaseDossierUseCase {
  const GetCaseDossierUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<FairPlayDossier> call({required int caseId}) =>
      _repository.getCaseDossier(caseId: caseId);
}
