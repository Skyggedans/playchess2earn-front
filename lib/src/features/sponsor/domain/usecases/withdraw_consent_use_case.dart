import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// One click, recorded. What was already paid stays paid.
class WithdrawConsentUseCase {
  const WithdrawConsentUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorConsent> call(int consentId) =>
      _repository.withdrawConsent(consentId);
}
