import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandStatementUseCase {
  const GetBrandStatementUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<SponsorStatementPage> call(
    String slug, {
    int? campaignId,
    int page = 0,
  }) => _repository.statement(slug, campaignId: campaignId, page: page);
}
