import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Takes an event out of a draft campaign. Answers the whole campaign.
class DetachCampaignEventUseCase {
  const DetachCampaignEventUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(
    String slug,
    int campaignId,
    String tournamentId,
  ) => _repository.detachEvent(slug, campaignId, tournamentId);
}
