import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/fair_play/data/models/fair_play_consent.dart';
import 'package:retrofit/retrofit.dart';

part 'fair_play_consent_api.g.dart';

/// The fair-play consent record (EG-825). Authenticated — construct it with
/// the authorized Dio.
@RestApi()
abstract class FairPlayConsentApi {
  factory FairPlayConsentApi(Dio dio, {String baseUrl}) = _FairPlayConsentApi;

  @GET('/fair-play/consent/@me')
  Future<FairPlayConsentModel> getMine({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/fair-play/consent')
  Future<FairPlayConsentModel> grant(
    @Body() FairPlayConsentGrantModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/fair-play/consent/{scope}')
  Future<FairPlayConsentModel> withdraw(
    @Path('scope') String scope, {
    @CancelRequest() CancelToken? cancelToken,
  });
}
