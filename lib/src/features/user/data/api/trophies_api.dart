import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/trophy.dart';
import 'package:retrofit/retrofit.dart';

part 'trophies_api.g.dart';

@RestApi()
abstract class TrophiesApi {
  factory TrophiesApi(Dio dio, {String baseUrl}) = _TrophiesApi;

  @GET('/user/{userId}/trophies')
  Future<List<TrophyModel>> getTrophies({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
