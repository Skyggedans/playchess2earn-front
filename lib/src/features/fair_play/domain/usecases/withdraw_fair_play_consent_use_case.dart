import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/repositories/fair_play_consent_repository.dart';

class WithdrawFairPlayConsentUseCase {
  const WithdrawFairPlayConsentUseCase({required this._repository});

  final FairPlayConsentRepository _repository;

  Future<FairPlayConsent> call(FairPlayConsentScope scope) =>
      _repository.withdraw(scope);
}
