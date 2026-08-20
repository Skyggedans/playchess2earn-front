import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/geo/data/models/geo.dart';
import 'package:retrofit/retrofit.dart';

part 'geo_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class GeoApi {
  factory GeoApi(Dio dio, {String baseUrl}) = _GeoApi;

  @GET('/geo/status')
  Future<GeoStatusModel> status({@CancelRequest() CancelToken? cancelToken});

  @GET('/geo/jurisdictions')
  Future<GeoJurisdictionsModel> jurisdictions({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/geo/notify')
  Future<void> notify({
    @Body() required GeoNotifyRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
