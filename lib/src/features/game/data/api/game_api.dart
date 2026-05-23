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
}
