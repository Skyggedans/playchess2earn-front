import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'mission_api.g.dart';

/// The player's side of sponsor missions.
///
/// Separate from `BrandApi` because it is not the brand's workspace: this is a
/// person seeing what they earned. There is no "list every mission" call — the
/// server answers only with what this player is eligible for and has made
/// progress on, which is the anti-farm rule: a farm account must not learn what
/// it is missing.
@RestApi(parser: .FlutterCompute)
abstract class MissionApi {
  factory MissionApi(Dio dio, {String baseUrl}) = _MissionApi;

  @GET('/missions')
  Future<List<MissionClaimModel>> mine({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/missions/claims/{claimId}')
  Future<MissionClaimModel> claim({
    @Path() required int claimId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The quiz, without its answer key.
  ///
  /// A 404 covers every reason at once — no such mission, not approved, not
  /// eligible — because telling a farm account which of those it was is
  /// telling it what to fix.
  @GET('/missions/{missionId}/quiz')
  Future<QuizAttemptModel> quiz({
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Graded on the server. The answers never travelled the other way.
  @POST('/missions/{missionId}/quiz')
  Future<QuizResultModel> answer({
    @Path() required int missionId,
    @Body() required QuizAnswersRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/missions/{missionId}/consent')
  Future<ConsentOfferModel> consentOffer({
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// No body: what is agreed to is the wording the server just showed, and a
  /// client that posted its own copy of it could post a different one.
  @POST('/missions/{missionId}/consent')
  Future<SponsorConsentModel> grantConsent({
    @Path() required int missionId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/missions/consents')
  Future<List<SponsorConsentModel>> consents({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Empty unless the caller holds a paid place on that settled event, so a
  /// player who did not win learns nothing about who did.
  @GET('/missions/media-consents')
  Future<List<MediaConsentOfferModel>> mediaConsentOffers({
    @Query('tournamentId') required String tournamentId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Idempotent: agreeing again refreshes the date.
  @POST('/missions/media-consents')
  Future<SponsorConsentModel> grantMediaConsent({
    @Body() required MediaConsentRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// One click, recorded, and what was already paid stays paid.
  @DELETE('/missions/consents/{consentId}')
  Future<SponsorConsentModel> withdrawConsent({
    @Path() required int consentId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
