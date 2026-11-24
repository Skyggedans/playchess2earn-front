import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/promotions/data/api/promotions_admin_api.dart';
import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_mapper.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_admin_repository.dart';

class PromotionsAdminRepositoryImpl implements PromotionsAdminRepository {
  PromotionsAdminRepositoryImpl({required this._api});

  final PromotionsAdminApi _api;

  @override
  Future<List<AdminPromotionCampaign>> list() => _guard(() async {
    final models = await _api.list();

    return models.map(adminPromotionToEntity).toList();
  });

  @override
  Future<AdminPromotionCampaign> get(int campaignId) =>
      _guard(() async => adminPromotionToEntity(await _api.get(campaignId)));

  @override
  Future<AdminPromotionCampaign> create(PromotionCampaignDraft draft) =>
      _guard(() async {
        final model = await _api.create(promotionDraftToRequest(draft));

        return adminPromotionToEntity(model);
      });

  @override
  Future<AdminPromotionCampaign> update(
    int campaignId,
    PromotionCampaignDraft draft,
  ) => _guard(() async {
    final model = await _api.update(campaignId, promotionDraftToRequest(draft));

    return adminPromotionToEntity(model);
  });

  @override
  Future<AdminPromotionCampaign> activate(int campaignId) => _guard(
    () async => adminPromotionToEntity(await _api.activate(campaignId)),
  );

  @override
  Future<AdminPromotionCampaign> close(int campaignId) =>
      _guard(() async => adminPromotionToEntity(await _api.close(campaignId)));

  @override
  Future<PromotionStats> stats(int campaignId) =>
      _guard(() async => promotionStatsToEntity(await _api.stats(campaignId)));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map ? data['message'] : null;

      throw PromotionAdminException(
        statusCode: error.response?.statusCode,
        message: message is String ? message : null,
      );
    }
  }
}
