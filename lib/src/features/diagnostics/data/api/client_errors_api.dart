import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/diagnostics/data/models/client_error_models.dart';
import 'package:retrofit/retrofit.dart';

part 'client_errors_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class ClientErrorsApi {
  factory ClientErrorsApi(Dio dio, {String baseUrl}) = _ClientErrorsApi;

  /// The endpoint is `permitAll`: the header is a courtesy that lets the
  /// server attribute the batch to a verified principal, and an expired or
  /// revoked token makes the request anonymous rather than a 401.
  @POST('/client-errors')
  Future<void> send({
    @Body() required ClientErrorBatchRequest body,
    @Header('Authorization') String? authorization,
  });
}
