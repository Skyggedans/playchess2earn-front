import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandCampaignsUseCase {
  const GetBrandCampaignsUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<List<SponsorCampaign>> call(String slug) =>
      _repository.campaigns(slug);
}
