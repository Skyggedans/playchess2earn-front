import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/promotions/data/models/promotion_models.dart';
import 'package:retrofit/retrofit.dart';

part 'promotions_api.g.dart';

/// The player side of the promotions engine (EG-815). The reads are public;
/// a signed-in caller's token adds their progress.
@RestApi()
abstract class PromotionsApi {
  factory PromotionsApi(Dio dio, {String baseUrl}) = _PromotionsApi;

  @GET('/promotions')
  Future<List<PromotionSummaryModel>> getLive();

  @GET('/promotions/{campaignId}')
  Future<PromotionDetailModel> getDetail(@Path() int campaignId);

  @POST('/promotions/{campaignId}/attempts')
  Future<PromotionAttemptModel> startAttempt(
    @Path() int campaignId, {
    @Body() required StartAttemptRequestModel body,
  });

  @GET('/promotions/{campaignId}/attempts/{attemptId}')
  Future<PromotionAttemptModel> getAttempt(
    @Path() int campaignId,
    @Path() int attemptId,
  );

  @POST('/promotions/{campaignId}/attempts/{attemptId}/steps')
  Future<PromotionStepResultModel> step(
    @Path() int campaignId,
    @Path() int attemptId, {
    @Body() required StepRequestModel body,
  });
}
