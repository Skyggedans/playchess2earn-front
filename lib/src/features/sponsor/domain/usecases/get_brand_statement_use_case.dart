import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/repositories/sponsor_repository.dart';

class GetBrandStatementUseCase {
  const GetBrandStatementUseCase({required this._repository});

  final SponsorRepository _repository;

  /// [after] is the previous page's `nextCursor`; null asks for the first.
  Future<SponsorStatementPage> call(
    String slug, {
    int? campaignId,
    String? after,
  }) => _repository.statement(slug, campaignId: campaignId, after: after);
}
