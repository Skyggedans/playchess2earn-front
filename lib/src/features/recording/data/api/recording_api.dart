import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'recording_api.g.dart';

@RestApi()
abstract class RecordingApi {
  factory RecordingApi(Dio dio, {String baseUrl}) = _RecordingApi;

  @DioResponseType(ResponseType.plain)
  @GET('/game/{gameId}/recording/token')
  Future<String> getRoomToken({
    @Path('gameId') required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
