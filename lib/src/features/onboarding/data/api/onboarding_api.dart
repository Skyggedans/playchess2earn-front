import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/onboarding/data/models/onboarding_models.dart';
import 'package:retrofit/retrofit.dart';

part 'onboarding_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class OnboardingApi {
  factory OnboardingApi(Dio dio, {String baseUrl}) = _OnboardingApi;

  @GET('/user/@me/onboarding')
  Future<OnboardingStateModel> getState({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/onboarding/lichess/start')
  Future<LichessStartResponseModel> startLichess({
    @Body() required LichessStartRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/onboarding/lichess/complete')
  Future<LinkedAccountModel> completeLichess({
    @Body() required LichessCompleteRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/onboarding/chesscom/start')
  Future<ChessComChallengeModel> startChessCom({
    @Body() required ChessComStartRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/onboarding/chesscom/verify')
  Future<ChessComVerifyModel> verifyChessCom({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/onboarding/complete')
  Future<OnboardingStateModel> complete({
    @Body() required OnboardingCompleteRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
