import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/models/analysis_credits.dart';
import 'package:retrofit/retrofit.dart';

part 'analysis_credits_api.g.dart';

/// The paid AI game analysis' credits (EG-807): what the player holds, the
/// packs on sale, and buying one from the wallet balance.
@RestApi()
abstract class AnalysisCreditsApi {
  factory AnalysisCreditsApi(Dio dio, {String baseUrl}) = _AnalysisCreditsApi;

  @GET('/analysis/credits')
  Future<AnalysisCreditsModel> getCredits({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/analysis/credits/purchase')
  Future<AnalysisCreditPurchaseModel> purchase({
    @Body() required AnalysisCreditPurchaseRequestModel body,
    @CancelRequest() CancelToken? cancelToken,
  });
}
