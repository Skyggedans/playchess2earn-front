import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/promotions/data/models/admin_promotion_models.dart';
import 'package:retrofit/retrofit.dart';

part 'promotions_admin_api.g.dart';

/// `/admin/promotions/**` — ADMIN only on the server (EG-815).
@RestApi()
abstract class PromotionsAdminApi {
  factory PromotionsAdminApi(Dio dio, {String baseUrl}) = _PromotionsAdminApi;

  @GET('/admin/promotions')
  Future<List<AdminPromotionCampaignModel>> list();

  @GET('/admin/promotions/{campaignId}')
  Future<AdminPromotionCampaignModel> get(@Path() int campaignId);

  @POST('/admin/promotions')
  Future<AdminPromotionCampaignModel> create(
    @Body() PromotionCampaignRequestModel body,
  );

  @PUT('/admin/promotions/{campaignId}')
  Future<AdminPromotionCampaignModel> update(
    @Path() int campaignId,
    @Body() PromotionCampaignRequestModel body,
  );

  @POST('/admin/promotions/{campaignId}/activate')
  Future<AdminPromotionCampaignModel> activate(@Path() int campaignId);

  @POST('/admin/promotions/{campaignId}/close')
  Future<AdminPromotionCampaignModel> close(@Path() int campaignId);

  @GET('/admin/promotions/{campaignId}/stats')
  Future<PromotionStatsModel> stats(@Path() int campaignId);
}
