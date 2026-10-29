import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandStatementCsvUseCase {
  const GetBrandStatementCsvUseCase({required this._repository});

  final SponsorRepository _repository;

  Future<BrandStatementCsv> call(String slug, {int? campaignId}) =>
      _repository.statementCsv(slug, campaignId: campaignId);
}
