import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModel, GameModelStatus;
import 'package:retrofit/retrofit.dart';

part 'lobby_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class LobbyApi {
  factory LobbyApi(Dio dio, {String baseUrl}) = _LobbyApi;

  @GET('/lobby')
  Future<LobbyResponse> getGames({
    @Query('status') GameModelStatus? status,
    @Query('owner') String? owner,
    @Query('page') int? page,
    @Query('size') int? size,
    @Query('sort') String? sort,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/lobby/{id}')
  Future<GameModel> getGameById({
    @Path('id') required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/lobby/challenges/incoming')
  Future<List<GameModel>> getIncomingChallenges({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/lobby')
  Future<GameModel> createGame({
    @Body() required CreateGameRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/lobby/{id}')
  Future<void> cancelGame({
    @Path() required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/lobby/{id}/accept')
  Future<GameModel> acceptGame({
    @Path() required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/lobby/challenge')
  Future<void> cancelAllChallenges({@CancelRequest() CancelToken? cancelToken});

  @PUT('/lobby/commission')
  Future<GameModel> setGameCommission({
    @Body() required SetCommissionRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
