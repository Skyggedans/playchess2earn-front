import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/settings/data/models/active_session_model.dart';
import 'package:retrofit/retrofit.dart';

part 'sessions_api.g.dart';

@RestApi()
abstract class SessionsApi {
  factory SessionsApi(Dio dio, {String baseUrl}) = _SessionsApi;

  @GET('/user/@me/sessions')
  Future<List<ActiveSessionModel>> getSessions({
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user/@me/sessions/{id}')
  Future<void> revoke({
    @Path() required String id,
    @CancelRequest() CancelToken? cancelToken,
  });
}
