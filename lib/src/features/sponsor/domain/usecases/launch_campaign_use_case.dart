import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

/// Funds a draft campaign. The platform's fee is escrowed here, not at create:
/// a draft is a plan, and a plan costs nothing.
class LaunchCampaignUseCase {
  const LaunchCampaignUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(String slug, int campaignId) =>
      _repository.launchCampaign(slug, campaignId);
}
