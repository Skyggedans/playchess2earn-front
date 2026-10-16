import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// A winner agreeing to be named by the brand that sponsored their event.
class GrantMediaConsentUseCase {
  const GrantMediaConsentUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorConsent> call(int campaignId, SponsorConsentPurpose purpose) =>
      _repository.grantMediaConsent(campaignId, purpose);
}
