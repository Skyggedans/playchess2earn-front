import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/repositories/fair_play_consent_repository.dart';

class GrantFairPlayConsentUseCase {
  const GrantFairPlayConsentUseCase({required this._repository});

  final FairPlayConsentRepository _repository;

  Future<FairPlayConsent> call({
    required FairPlayConsentScope scope,
    required int version,
  }) => _repository.grant(scope: scope, version: version);
}
