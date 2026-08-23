import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class CancelCampaignUseCase {
  const CancelCampaignUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(String slug, int campaignId) =>
      _repository.cancelCampaign(slug, campaignId);
}
