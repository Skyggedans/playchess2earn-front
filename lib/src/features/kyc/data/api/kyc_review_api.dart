import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/kyc/data/models/kyc_review.dart';
import 'package:retrofit/retrofit.dart';

part 'kyc_review_api.g.dart';

/// `/admin/kyc/**` — the review queue, ADMIN only on the server.
@RestApi()
abstract class KycReviewApi {
  factory KycReviewApi(Dio dio, {String baseUrl}) = _KycReviewApi;

  @GET('/admin/kyc')
  Future<List<KycReviewModel>> queue(@Query('status') String status);

  @POST('/admin/kyc/{id}/approve')
  Future<KycReviewModel> approve(
    @Path() int id,
    @Body() KycApproveRequestModel body,
  );

  @POST('/admin/kyc/{id}/reject')
  Future<KycReviewModel> reject(
    @Path() int id,
    @Body() KycRejectRequestModel body,
  );

  @GET('/admin/kyc/{id}/documents/{kind}')
  Future<KycDocumentUrlModel> documentUrl(@Path() int id, @Path() String kind);
}
