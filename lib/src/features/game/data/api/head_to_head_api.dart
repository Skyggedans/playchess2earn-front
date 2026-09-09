import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/models/head_to_head_model.dart';
import 'package:retrofit/retrofit.dart';

part 'head_to_head_api.g.dart';

@RestApi()
abstract class HeadToHeadApi {
  factory HeadToHeadApi(Dio dio, {String baseUrl}) = _HeadToHeadApi;

  @GET('/game/{gameId}/h2h')
  Future<HeadToHeadModel> getHeadToHead({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
