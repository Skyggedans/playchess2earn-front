import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/bot_game.dart';
import 'package:retrofit/retrofit.dart';

part 'bot_game_api.g.dart';

/// Games against the computer (EG-883), offered once a free search has found
/// nobody.
@RestApi()
abstract class BotGameApi {
  factory BotGameApi(Dio dio, {String baseUrl}) = _BotGameApi;

  @POST('/bot-games')
  Future<BotGameModel> start({
    @Body() required BotGameRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
