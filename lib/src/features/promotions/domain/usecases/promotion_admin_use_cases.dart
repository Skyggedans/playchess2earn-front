import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/repositories/promotions_admin_repository.dart';

class ListAdminPromotionsUseCase {
  const ListAdminPromotionsUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<List<AdminPromotionCampaign>> call() => _repository.list();
}

class GetAdminPromotionUseCase {
  const GetAdminPromotionUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<AdminPromotionCampaign> call(int campaignId) =>
      _repository.get(campaignId);
}

/// Creates a draft, or replaces one when [campaignId] is given.
class SavePromotionDraftUseCase {
  const SavePromotionDraftUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<AdminPromotionCampaign> call(
    PromotionCampaignDraft draft, {
    int? campaignId,
  }) => campaignId == null
      ? _repository.create(draft)
      : _repository.update(campaignId, draft);
}

class ActivatePromotionUseCase {
  const ActivatePromotionUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<AdminPromotionCampaign> call(int campaignId) =>
      _repository.activate(campaignId);
}

class ClosePromotionUseCase {
  const ClosePromotionUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<AdminPromotionCampaign> call(int campaignId) =>
      _repository.close(campaignId);
}

class GetPromotionStatsUseCase {
  const GetPromotionStatsUseCase({required this._repository});

  final PromotionsAdminRepository _repository;

  Future<PromotionStats> call(int campaignId) => _repository.stats(campaignId);
}
