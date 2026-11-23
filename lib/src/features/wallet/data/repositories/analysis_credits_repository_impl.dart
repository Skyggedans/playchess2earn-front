import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/api/analysis_credits_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/analysis_credits_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/analysis_credits_repository.dart';

class AnalysisCreditsRepositoryImpl implements AnalysisCreditsRepository {
  AnalysisCreditsRepositoryImpl({required this._api});

  final AnalysisCreditsApi _api;

  @override
  Future<AnalysisCredits> getCredits() async {
    final model = await _api.getCredits();

    return analysisCreditsModelToEntity(model);
  }

  @override
  Future<AnalysisCreditPurchase> purchase({
    required String packId,
    required String idempotencyKey,
  }) async {
    try {
      final model = await _api.purchase(
        body: AnalysisCreditPurchaseRequestModel(
          packId: packId,
          idempotencyKey: idempotencyKey,
        ),
      );

      return analysisCreditPurchaseModelToEntity(model);
    } on DioException catch (error) {
      throw AnalysisCreditPurchaseException(refusalOf(error));
    }
  }

  /// The refusal a failed purchase reads as, by the server's code first: two
  /// refusals sharing a status are two different screens.
  static AnalysisCreditPurchaseRefusal refusalOf(DioException error) {
    final data = error.response?.data;
    final code = data is Map ? data['error'] : null;

    return switch ((error.response?.statusCode, code)) {
      (_, 'ANALYSIS_INSUFFICIENT_FUNDS') => .insufficientFunds,
      (_, 'RG_TIMEOUT_ACTIVE' || 'RG_SELF_EXCLUDED') => .paused,
      (423, _) => .accountLocked,
      (404, _) => .packUnavailable,
      _ => .failed,
    };
  }
}
