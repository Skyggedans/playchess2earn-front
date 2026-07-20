import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/referral.dart';
import 'package:retrofit/retrofit.dart';

part 'referral_api.g.dart';

@RestApi()
abstract class ReferralApi {
  factory ReferralApi(Dio dio, {String baseUrl}) = _ReferralApi;

  @GET('/user/@me/referrals')
  Future<ReferralSummaryModel> getSummary({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me/referrals/invites')
  Future<List<ReferralInviteModel>> getInvites({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me/referrals/history')
  Future<List<ReferralHistoryEntryModel>> getHistory({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user/@me/referrals/privacy')
  Future<ReferralSummaryModel> setPrivacy({
    @Body() required ReferralPrivacyModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/referral/leaderboard')
  Future<ReferralLeaderboardModel> getLeaderboard({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/referral/claim')
  Future<void> claim({
    @Body() required ReferralClaimModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/referral/{code}')
  Future<ReferralPreviewModel> getPreview({
    @Path() required String code,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/referral/{code}/visit')
  Future<void> recordVisit({
    @Path() required String code,
    @CancelRequest() CancelToken? cancelToken,
  });
}
