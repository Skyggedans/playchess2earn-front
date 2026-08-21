import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:retrofit/retrofit.dart';

part 'responsible_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class ResponsibleApi {
  factory ResponsibleApi(Dio dio, {String baseUrl}) = _ResponsibleApi;

  @GET('/user/@me/responsible')
  Future<ResponsibleStatusModel> status({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user/@me/responsible/limits')
  Future<ResponsibleStatusModel> updateLimit({
    @Body() required ResponsibleLimitUpdateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user/@me/responsible/limits/{field}/pending')
  Future<ResponsibleStatusModel> cancelPendingRaise({
    @Path() required String field,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user/@me/responsible/reality-check')
  Future<ResponsibleStatusModel> setRealityCheck({
    @Body() required ResponsibleRealityCheckRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/responsible/break')
  Future<ResponsibleStatusModel> startBreak({
    @Body() required ResponsibleBreakCreateRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/@me/responsible/reopen')
  Future<ResponsibleStatusModel> requestReopen({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me/responsible/pulse')
  Future<ResponsibleSessionPulseModel> sessionPulse({
    @Query('since') required int since,
    @CancelRequest() CancelToken? cancelToken,
  });
}
