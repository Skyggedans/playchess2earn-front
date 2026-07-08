import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'devices_api.g.dart';

/// Push device-token registry (`/user/@me/devices`). Authenticated — construct
/// with the authorized Dio.
@RestApi()
abstract class DevicesApi {
  factory DevicesApi(Dio dio, {String baseUrl}) = _DevicesApi;

  @POST('/user/@me/devices')
  Future<void> registerDevice({@Body() required Map<String, dynamic> body});

  @DELETE('/user/@me/devices/{token}')
  Future<void> unregisterDevice({@Path() required String token});
}
