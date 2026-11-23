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

  /// The waiting list, filtered by the server.
  ///
  /// `time` and `timeIncrement` are MILLISECONDS — the units the column holds
  /// and the units a Duration serialises to everywhere else on this wire — and
  /// they match exactly, so they answer "3+2", never "any blitz". `speed` is the
  /// range question, resolved against `time + 40 * timeIncrement` server-side.
  @GET('/lobby')
  Future<LobbyResponse> getGames({
    @Query('status') GameModelStatus? status,
    @Query('owner') String? owner,
    @Query('page') int? page,
    @Query('size') int? size,
    @Query('sort') String? sort,
    @Query('variant') String? variant,
    @Query('speed') String? speed,
    @Query('time') int? time,
    @Query('timeIncrement') int? timeIncrement,
    @Query('bet') double? bet,
    @Query('recordable') bool? recordable,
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

  @GET('/lobby/challenges/outgoing')
  Future<List<GameModel>> getOutgoingChallenges({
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

  /// [screenCapable] is the joiner's declaration for a recorded game. The
  /// accept has no body, so it travels as a query parameter, and a null — an
  /// unrecorded game — is dropped from the URL rather than sent.
  @PUT('/lobby/{id}/accept')
  Future<GameModel> acceptGame({
    @Path() required String id,
    @Query('screenCapable') bool? screenCapable,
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
