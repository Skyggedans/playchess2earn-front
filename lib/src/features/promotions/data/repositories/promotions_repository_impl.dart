import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/promotions/data/api/promotions_api.dart';
import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_mapper.dart';
import 'package:playchess2earn/src/features/promotions/data/models/promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_repository.dart';

class PromotionsRepositoryImpl implements PromotionsRepository {
  PromotionsRepositoryImpl({required this._api});

  final PromotionsApi _api;

  @override
  Future<List<PromotionSummary>> getLive() => _guard(() async {
    final models = await _api.getLive();

    return models.map(promotionSummaryToEntity).toList();
  });

  @override
  Future<PromotionDetail> getDetail(int campaignId) => _guard(() async {
    final model = await _api.getDetail(campaignId);

    return promotionDetailToEntity(model);
  });

  @override
  Future<PromotionAttempt> startAttempt(
    int campaignId, {
    required String clientAttemptId,
  }) => _guard(() async {
    final model = await _api.startAttempt(
      campaignId,
      body: StartAttemptRequestModel(clientAttemptId: clientAttemptId),
    );

    return promotionAttemptToEntity(model);
  });

  @override
  Future<PromotionAttempt> getAttempt(int campaignId, int attemptId) =>
      _guard(() async {
        final model = await _api.getAttempt(campaignId, attemptId);

        return promotionAttemptToEntity(model);
      });

  @override
  Future<PromotionStepResult> step(
    int campaignId,
    int attemptId, {
    required String clientStepId,
  }) => _guard(() async {
    final model = await _api.step(
      campaignId,
      attemptId,
      body: StepRequestModel(clientStepId: clientStepId),
    );

    return promotionStepResultToEntity(model);
  });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw PromotionException(refusalOf(error));
    }
  }

  /// The refusal a failed call reads as, by the server's code first: the
  /// gates share their statuses (403, 409, 423), and each reads differently.
  static PromotionRefusal refusalOf(DioException error) {
    final data = error.response?.data;
    final code = data is Map ? data['error'] : null;

    return switch ((error.response?.statusCode, code)) {
      (_, 'PROMO_NOT_LIVE') => .notLive,
      (_, 'PROMO_NOT_ELIGIBLE') => .notEligible,
      (_, 'PROMO_NO_PAWNS') => .noPawns,
      (_, 'PROMO_DAILY_CAP') => .dailyCap,
      (_, 'PROMO_REGION_EXCLUDED') => .regionExcluded,
      (_, 'PROMO_ATTEMPT_FINISHED') => .attemptFinished,
      (_, 'RG_TIMEOUT_ACTIVE') => .timeout,
      (_, 'RG_SELF_EXCLUDED') => .selfExcluded,
      (_, 'GEO_BLOCKED') => .geoBlocked,
      (_, 'GEO_FREE_PLAY_ONLY') => .geoFreePlayOnly,
      (401, _) => .signInRequired,
      (403, _) => .forbidden,
      (404, _) => .notFound,
      (423, _) => .accountLocked,
      _ => .failed,
    };
  }
}
