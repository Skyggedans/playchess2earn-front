import 'package:dio/dio.dart' hide Headers;
import 'package:playchess2earn/src/features/kickstarter/data/models/kickstarter_models.dart';
import 'package:retrofit/retrofit.dart';

part 'kickstarter_api.g.dart';

/// The Kickstarter campaign's public and creator-facing endpoints (EG-874,
/// EG-875). The sign-up and confirm calls are open to guests; the creator
/// dashboard needs the signed-in account.
@RestApi()
abstract class KickstarterApi {
  factory KickstarterApi(Dio dio, {String baseUrl}) = _KickstarterApi;

  @GET('/kickstarter/campaign')
  Future<KickstarterCampaignModel> campaign();

  @GET('/kickstarter/page')
  Future<KickstarterLandingModel> landing();

  @POST('/kickstarter/subscriptions')
  Future<void> subscribe(@Body() SubscribeModel body);

  @POST('/kickstarter/subscriptions/confirm')
  Future<void> confirmSubscription(@Body() ConfirmTokenModel body);

  @POST('/kickstarter/poll/vote')
  Future<KickstarterPollModel> vote(@Body() VoteModel body);

  @POST('/kickstarter/share-link')
  Future<ShareLinkModel> shareLink();

  @GET('/kickstarter/backers')
  Future<BackerWallModel> backers({
    @Query('page') int page = 0,
    @Query('q') String? query,
  });

  @GET('/kickstarter/backer/me')
  Future<MyBackerModel> myBacker();

  @POST('/kickstarter/backer/link')
  Future<void> requestBackerLink(@Body() EmailModel body);

  @POST('/kickstarter/backer/link/confirm')
  Future<void> confirmBackerLink(@Body() CodeModel body);

  @PUT('/kickstarter/backer/me/wall')
  Future<void> updateBackerWall(@Body() WallSettingsModel body);

  @POST('/kickstarter/creators')
  Future<void> apply(@Body() CreatorApplicationModel body);

  @POST('/kickstarter/creators/confirm')
  Future<void> confirmApplication(@Body() ConfirmTokenModel body);

  @GET('/kickstarter/creators/me')
  Future<CreatorDashboardModel> dashboard();

  @POST('/kickstarter/creators/me/publications')
  Future<CreatorPublicationModel> addPublication(
    @Body() NewPublicationModel body,
  );
}

/// The campaign's admin side (EG-874, EG-875). ADMIN only on the server.
@RestApi()
abstract class KickstarterAdminApi {
  factory KickstarterAdminApi(Dio dio, {String baseUrl}) = _KickstarterAdminApi;

  @GET('/admin/kickstarter/campaign')
  Future<KickstarterCampaignModel> campaign();

  @PUT('/admin/kickstarter/campaign')
  Future<KickstarterCampaignModel> updateCampaign(
    @Body() KickstarterCampaignModel body,
  );

  @POST('/admin/kickstarter/backers/import')
  @Headers({'Content-Type': 'text/csv'})
  Future<BackerImportResultModel> importBackers(@Body() String csv);

  @GET('/admin/kickstarter/backers')
  Future<List<AdminBackerModel>> backers();

  @GET('/admin/kickstarter/badge-tiers')
  Future<BadgeTiersModel> badgeTiers();

  @PUT('/admin/kickstarter/badge-tiers')
  Future<BadgeTiersModel> saveBadgeTiers(@Body() BadgeTiersModel body);

  @GET('/admin/kickstarter/content')
  Future<KickstarterContentModel> content();

  @PUT('/admin/kickstarter/content')
  Future<KickstarterContentModel> saveContent(
    @Body() KickstarterContentModel body,
  );

  @GET('/admin/kickstarter/creators')
  Future<List<AdminCreatorModel>> creators({
    @Query('status') String? status,
    @Query('q') String? query,
  });

  @POST('/admin/kickstarter/creators/{id}/approve')
  Future<AdminCreatorModel> approve(@Path() int id);

  @POST('/admin/kickstarter/creators/{id}/reject')
  Future<AdminCreatorModel> reject(@Path() int id);

  @PUT('/admin/kickstarter/publications/{id}/verified')
  Future<CreatorPublicationModel> verifyPublication(
    @Path() int id,
    @Query('verified') bool verified,
  );

  @GET('/admin/kickstarter/tags.csv')
  Future<String> tagsCsv();

  @GET('/admin/kickstarter/subscriptions.csv')
  Future<String> subscriptionsCsv();

  @GET('/admin/kickstarter/results')
  Future<List<TagResultModel>> results();

  @PUT('/admin/kickstarter/results')
  Future<TagResultModel> upsertResult(@Body() TagResultModel body);

  @POST('/admin/kickstarter/results/import')
  @Headers({'Content-Type': 'text/csv'})
  Future<List<TagResultModel>> importResults(@Body() String csv);

  @GET('/admin/kickstarter/creator-funnel')
  Future<List<CreatorFunnelRowModel>> funnel();

  @GET('/admin/kickstarter/pool')
  Future<CreatorPoolModel> pool();

  @GET('/admin/kickstarter/payouts')
  Future<List<CreatorPayoutModel>> payouts();

  @POST('/admin/kickstarter/payouts/generate')
  Future<List<CreatorPayoutModel>> generatePayouts();

  @PUT('/admin/kickstarter/payouts/{id}')
  Future<CreatorPayoutModel> updatePayout(
    @Path() int id,
    @Body() PayoutUpdateModel body,
  );

  @GET('/admin/kickstarter/payouts.csv')
  Future<String> payoutsCsv();
}
