import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GrantConsentUseCase {
  const GrantConsentUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorConsent> call(int missionId) =>
      _repository.grantConsent(missionId);
}
