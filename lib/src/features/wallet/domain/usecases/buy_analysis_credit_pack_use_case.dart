import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/analysis_credits_repository.dart';

class BuyAnalysisCreditPackUseCase {
  const BuyAnalysisCreditPackUseCase({required this._repository});

  final AnalysisCreditsRepository _repository;

  /// Buys [pack]. The same [idempotencyKey] sent again — a retry after a lost
  /// answer — buys it once.
  Future<AnalysisCreditPurchase> call(
    AnalysisCreditPack pack, {
    required String idempotencyKey,
  }) => _repository.purchase(packId: pack.id, idempotencyKey: idempotencyKey);
}
