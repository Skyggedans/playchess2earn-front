import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/models/game_round_model.dart';
import 'package:retrofit/retrofit.dart';

part 'game_rounds_api.g.dart';

@RestApi()
abstract class GameRoundsApi {
  factory GameRoundsApi(Dio dio, {String baseUrl}) = _GameRoundsApi;

  @GET('/game/{gameId}/rounds')
  Future<List<GameRoundModel>> getRounds({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
