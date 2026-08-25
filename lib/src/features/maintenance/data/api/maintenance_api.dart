import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/maintenance/data/models/maintenance.dart';
import 'package:retrofit/retrofit.dart';

part 'maintenance_api.g.dart';

/// The one endpoint that keeps answering while everything else returns 503.
///
/// The path is spelled out in [MaintenanceInterceptor] too, which exempts it
/// from its own failure counting: a probe that counted its own failures would
/// arm the alarm it was sent to check.
@RestApi(parser: .FlutterCompute)
abstract class MaintenanceApi {
  factory MaintenanceApi(Dio dio, {String baseUrl}) = _MaintenanceApi;

  @GET('/maintenance/status')
  Future<MaintenanceStatusModel> status({
    @CancelRequest() CancelToken? cancelToken,
  });
}
