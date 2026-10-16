import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// What the brand behind a settled event asks this winner, one row per purpose.
class GetMediaConsentOffersUseCase {
  const GetMediaConsentOffersUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<MediaConsentOffer>> call(String tournamentId) =>
      _repository.mediaConsentOffers(tournamentId);
}
