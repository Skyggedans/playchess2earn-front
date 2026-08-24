import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// What a brand is asking for, in the words the player would agree to.
class GetConsentOfferUseCase {
  const GetConsentOfferUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<ConsentOffer> call(int missionId) =>
      _repository.consentOffer(missionId);
}
