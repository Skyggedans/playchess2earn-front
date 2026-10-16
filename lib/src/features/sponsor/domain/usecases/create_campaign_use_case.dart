import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class CreateCampaignUseCase {
  const CreateCampaignUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorCampaign> call(
    String slug, {
    required String name,
    required double prizeBoostBudget,
    double missionBudget = 0,
    String? packageId,
  }) => _repository.createCampaign(
    slug,
    name: name,
    prizeBoostBudget: prizeBoostBudget,
    missionBudget: missionBudget,
    packageId: packageId,
  );
}
