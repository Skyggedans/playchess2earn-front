import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'sponsor_api.g.dart';

/// The public read side of a brand.
///
/// Every path here is served unauthenticated — a brand page has to render for a
/// signed-out visitor and be crawlable — so this one goes through the plain
/// `dio`, not the authorized one.
@RestApi(parser: .FlutterCompute)
abstract class SponsorApi {
  factory SponsorApi(Dio dio, {String baseUrl}) = _SponsorApi;

  @GET('/sponsors')
  Future<List<SponsorListingModel>> directory({
    @Query('page') int page = 0,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/sponsors/packages')
  Future<List<SponsorPackageModel>> packages({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/sponsors/placements')
  Future<List<SponsorPlacementModel>> placements({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The mission templates a brand can buy, for the showcase. Anonymous: the
  /// brand-side list of the same shape sits behind sign-in and says which of
  /// them this deployment can measure; this one only says what exists.
  @GET('/sponsors/mission-templates')
  Future<List<SponsorMissionTemplateModel>> missionCatalog({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// What the missions of one event have paid. Anonymous: the tournament page
  /// quotes it to everyone, and it carries counts and sums, no names.
  @GET('/missions/summary')
  Future<MissionPayoutSummaryModel> missionPayoutSummary({
    @Query('tournamentId') required String tournamentId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/sponsors/{slug}')
  Future<SponsorProfileModel> page({
    @Path() required String slug,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// 204 whatever the slug, so the call cannot be used to probe for brands.
  @POST('/sponsors/{slug}/visit')
  Future<void> recordPageOpen({@Path() required String slug});

  /// 204 whatever the slug, like [recordPageOpen].
  @POST('/sponsors/{slug}/perk/copy')
  Future<void> recordPerkCopy({@Path() required String slug});

  /// A batch of impressions and clicks (EG-785). 204 whatever is in it.
  @POST('/sponsors/beacon')
  Future<void> recordBeacons({@Body() required SponsorBeaconRequest request});
}
