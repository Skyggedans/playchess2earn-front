import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/models/network_mode.dart';
import 'package:retrofit/retrofit.dart';

part 'network_mode_api.g.dart';

/// The deployment's network mode (EG-852). Public: the test site's ribbon
/// shows before anyone signs in.
@RestApi()
abstract class NetworkModeApi {
  factory NetworkModeApi(Dio dio, {String baseUrl}) = _NetworkModeApi;

  @GET('/crypto/network')
  Future<NetworkModeModel> getMode();
}
