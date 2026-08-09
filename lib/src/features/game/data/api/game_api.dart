import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:retrofit/retrofit.dart';

part 'game_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class GameApi {
  factory GameApi(Dio dio, {String baseUrl}) = _GameApi;

  @GET('/lobby/{id}')
  Future<GameModel> getById({
    @Path('id') required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Settles a win by abandonment now instead of waiting for the server's own
  /// sweep. Authenticated — it moves money — so it goes over the authorized dio.
  @POST('/game/{id}/claim-forfeit')
  Future<void> claimForfeit({
    @Path('id') required String id,
    @CancelRequest() CancelToken? cancelToken,
  });
}
