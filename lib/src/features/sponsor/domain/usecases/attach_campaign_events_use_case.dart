import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Puts events into a campaign, all or none. Answers the whole campaign.
class AttachCampaignEventsUseCase {
  const AttachCampaignEventsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(
    String slug,
    int campaignId,
    List<String> tournamentIds,
  ) => _repository.attachEvents(slug, campaignId, tournamentIds);
}
