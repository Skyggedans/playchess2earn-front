import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';

/// The admin side of the promotions engine (`/admin/promotions/**`, ADMIN).
/// A refused write throws a [PromotionAdminException].
abstract interface class PromotionsAdminRepository {
  Future<List<AdminPromotionCampaign>> list();

  Future<AdminPromotionCampaign> get(int campaignId);

  Future<AdminPromotionCampaign> create(PromotionCampaignDraft draft);

  /// Replaces a draft; refused once it is published.
  Future<AdminPromotionCampaign> update(
    int campaignId,
    PromotionCampaignDraft draft,
  );

  Future<AdminPromotionCampaign> activate(int campaignId);

  Future<AdminPromotionCampaign> close(int campaignId);

  Future<PromotionStats> stats(int campaignId);
}
