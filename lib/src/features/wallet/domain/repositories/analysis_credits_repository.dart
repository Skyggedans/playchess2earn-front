import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';

abstract interface class AnalysisCreditsRepository {
  Future<AnalysisCredits> getCredits();

  /// Buys [packId] once per [idempotencyKey]; throws
  /// [AnalysisCreditPurchaseException] when the server refuses.
  Future<AnalysisCreditPurchase> purchase({
    required String packId,
    required String idempotencyKey,
  });
}
