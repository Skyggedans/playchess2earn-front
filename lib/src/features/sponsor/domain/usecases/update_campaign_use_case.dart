import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class UpdateCampaignUseCase {
  const UpdateCampaignUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(
    String slug,
    int campaignId, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
  }) => _repository.updateCampaign(
    slug,
    campaignId,
    name: name,
    prizeBoostBudget: prizeBoostBudget,
    missionBudget: missionBudget,
  );
}
