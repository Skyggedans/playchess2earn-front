import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc.dart';
import 'package:retrofit/retrofit.dart';

part 'kyc_api.g.dart';

/// Identity verification, as the person being verified sees it.
///
/// All three answer the same shape, so a screen that has just uploaded, just
/// submitted, or is merely polling has one thing to render.
@RestApi()
abstract class KycApi {
  factory KycApi(Dio dio, {String baseUrl}) = _KycApi;

  @GET('/kyc')
  Future<KycStandingModel> getStanding({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/kyc/documents')
  @MultiPart()
  Future<KycStandingModel> uploadDocument({
    @Query('kind') required String kind,
    @Part(name: 'file') required MultipartFile file,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/kyc/submit')
  Future<KycStandingModel> submit({@CancelRequest() CancelToken? cancelToken});
}
