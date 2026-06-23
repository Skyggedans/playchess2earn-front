import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_game.dart';
import 'package:retrofit/retrofit.dart';

part 'profile_games_api.g.dart';

@RestApi()
abstract class ProfileGamesApi {
  factory ProfileGamesApi(Dio dio, {String baseUrl}) = _ProfileGamesApi;

  @GET('/game/history/{userId}')
  Future<List<ProfileGameModel>> getUserGames({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
