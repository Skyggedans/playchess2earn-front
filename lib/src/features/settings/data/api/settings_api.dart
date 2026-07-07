import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/settings/data/models/user_settings_model.dart';
import 'package:retrofit/retrofit.dart';

part 'settings_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class SettingsApi {
  factory SettingsApi(Dio dio, {String baseUrl}) = _SettingsApi;

  @GET('/user/@me/settings')
  Future<UserSettingsModel> getSettings({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user/@me/settings')
  Future<UserSettingsModel> updateSettings({
    @Body() required UserSettingsModel settings,
    @CancelRequest() CancelToken? cancelToken,
  });
}
