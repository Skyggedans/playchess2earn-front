import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'brand_api.g.dart';

/// The private side of a brand: registering one, editing it, staffing it.
///
/// Separate from `SponsorApi` because the two sit on different sides of the
/// auth line — everything here goes through the authorized `dio` and every path
/// is guarded server-side by the caller's role on the brand.
@RestApi(parser: .FlutterCompute)
abstract class BrandApi {
  factory BrandApi(Dio dio, {String baseUrl}) = _BrandApi;

  @GET('/brands')
  Future<List<BrandSummaryModel>> myBrands({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands')
  Future<BrandModel> register({
    @Body() required BrandCreateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}')
  Future<BrandModel> brand({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/brands/{slug}')
  Future<BrandModel> update({
    @Path() required String slug,
    @Body() required BrandUpdateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/submit')
  Future<BrandModel> submit({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Team changes all answer with the whole brand, so a screen can replace
  /// what it holds instead of reading it again.
  @POST('/brands/{slug}/members')
  Future<BrandModel> addMember({
    @Path() required String slug,
    @Body() required BrandMemberAddRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/brands/{slug}/members/{userId}')
  Future<BrandModel> changeMemberRole({
    @Path() required String slug,
    @Path() required int userId,
    @Body() required BrandMemberRoleRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/brands/{slug}/members/{userId}')
  Future<BrandModel> removeMember({
    @Path() required String slug,
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/members/{userId}/billing')
  Future<BrandModel> setBillingMember({
    @Path() required String slug,
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/dashboard')
  Future<BrandDashboardModel> dashboard({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/budget')
  Future<BrandBudgetModel> budget({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// One page of the money statement, newest first. A null [campaignId] is
  /// left out of the query and means every campaign.
  ///
  /// [after] is the `nextCursor` the previous page carried, and is left out
  /// for the first one — the ledger is written while it is read, and a page
  /// number counted from the top of it would serve a row twice (EG-633).
  @GET('/brands/{slug}/statement')
  Future<SponsorStatementPageModel> statement({
    @Path() required String slug,
    @Query('campaignId') int? campaignId,
    @Query('after') String? after,
    @Query('size') int size = 50,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The whole statement as the server's CSV text.
  ///
  /// `ResponseType.plain` keeps Dio from trying to parse a spreadsheet as JSON,
  /// and `Accept` is a parameter with a default for the same reason as the PGN
  /// export: `createDio` sets `Accept: application/json` on every request, and
  /// an endpoint that produces `text/csv` would answer 406.
  /// The whole response and not just its body: whether the server stopped at
  /// its ceiling is a header, so that the viewer can be told without the app
  /// having to read the spreadsheet it just handed them (EG-633).
  @GET('/brands/{slug}/statement.csv')
  @DioResponseType(.plain)
  Future<HttpResponse<String>> statementCsv({
    @Path() required String slug,
    @Query('campaignId') int? campaignId,
    @Header('Accept') String accept = 'text/csv',
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/campaigns')
  Future<List<SponsorCampaignModel>> campaigns({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/campaigns/{campaignId}')
  Future<SponsorCampaignModel> campaign({
    @Path() required String slug,
    @Path() required int campaignId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/campaigns')
  Future<SponsorCampaignModel> createCampaign({
    @Path() required String slug,
    @Body() required SponsorCampaignRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/brands/{slug}/campaigns/{campaignId}')
  Future<SponsorCampaignModel> updateCampaign({
    @Path() required String slug,
    @Path() required int campaignId,
    @Body() required SponsorCampaignRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/campaigns/{campaignId}/launch')
  Future<SponsorCampaignModel> launchCampaign({
    @Path() required String slug,
    @Path() required int campaignId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/campaigns/{campaignId}/cancel')
  Future<SponsorCampaignModel> cancelCampaign({
    @Path() required String slug,
    @Path() required int campaignId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/mission-templates')
  Future<List<SponsorMissionTemplateModel>> missionTemplates({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Who currently agrees to be named by this brand. A withdrawn row is gone
  /// rather than marked, so the list cannot be read as a soft no.
  @GET('/brands/{slug}/consents')
  Future<List<SponsorConsentModel>> consents({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/events/available')
  Future<List<SponsorAvailableEventModel>> availableEvents({
    @Path() required String slug,
    @Query('campaignId') required int campaignId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/campaigns/{campaignId}/events')
  Future<SponsorCampaignModel> attachEvents({
    @Path() required String slug,
    @Path() required int campaignId,
    @Body() required SponsorEventsAttachRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/brands/{slug}/campaigns/{campaignId}/events/{tournamentId}')
  Future<SponsorCampaignModel> detachEvent({
    @Path() required String slug,
    @Path() required int campaignId,
    @Path() required String tournamentId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/brands/{slug}/campaigns/{campaignId}/missions')
  Future<List<SponsorMissionModel>> missions({
    @Path() required String slug,
    @Path() required int campaignId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/campaigns/{campaignId}/missions')
  Future<SponsorMissionModel> createMission({
    @Path() required String slug,
    @Path() required int campaignId,
    @Body() required SponsorMissionRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/brands/{slug}/campaigns/{campaignId}/missions/{missionId}')
  Future<void> deleteMission({
    @Path() required String slug,
    @Path() required int campaignId,
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The quiz behind one mission, as its author sees it — answer key included.
  @GET('/brands/{slug}/missions/{missionId}/quiz')
  Future<SponsorQuizModel> quiz({
    @Path() required String slug,
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Saving sends an approved quiz back to draft, on the server's side: what a
  /// reviewer read is not what would then be served.
  @PUT('/brands/{slug}/missions/{missionId}/quiz')
  Future<SponsorQuizModel> saveQuiz({
    @Path() required String slug,
    @Path() required int missionId,
    @Body() required SponsorQuizSaveRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/brands/{slug}/missions/{missionId}/quiz/submit')
  Future<SponsorQuizModel> submitQuiz({
    @Path() required String slug,
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Multipart, like the avatar endpoint.
  ///
  /// A `MultipartFile` and not a byte list: declared as bytes, retrofit
  /// generates `MultipartFile.fromBytes(file, filename: null)`, and Dio gives a
  /// part with no filename `application/octet-stream` — which
  /// `SponsorLogoService` refuses, because it only accepts image types. This
  /// upload could never have succeeded.
  @POST('/brands/{slug}/logo')
  @MultiPart()
  Future<BrandModel> uploadLogo({
    @Path() required String slug,
    @Part(name: 'file') required MultipartFile file,
    @CancelRequest() CancelToken? cancelToken,
  });
}
