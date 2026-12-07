import 'package:playchess2earn/src/features/matchmaking/data/api/bot_game_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/bot_game.dart';

/// No cancel token: starting a game is an intentional act, and a request cut
/// off by the page going away would leave a game nobody opens.
class BotGameRemoteDataSource {
  BotGameRemoteDataSource(this._api);

  final BotGameApi _api;

  Future<BotGameModel> start(BotGameRequest request) {
    return _api.start(request: request);
  }
}
