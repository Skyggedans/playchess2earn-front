import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/game_pgn_request.dart';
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

  /// The caller's own games as one PGN file.
  ///
  /// `Accept` is a parameter with a default rather than a `@Headers`
  /// annotation: retrofit_generator 10.2.7 cannot const-resolve `@Headers` on
  /// this analyzer and fails the whole build with "Could not resolve
  /// annotation". It is not decoration either way — `createDio` sets
  /// `Accept: application/json` on every request and the handler declares
  /// `produces = application/x-chess-pgn`, so without the override the server
  /// answers 406 and no PGN is ever seen. Verified against the running backend
  /// before this method existed.
  ///
  /// `ResponseType.plain` keeps Dio from trying to parse a chess file as JSON.
  @POST('/game/pgn')
  @DioResponseType(ResponseType.plain)
  Future<String> exportPgn({
    @Body() required GamePgnRequestModel request,
    @Header('Accept') String accept = 'application/x-chess-pgn',
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Marks a game in the caller's own history (EG-655).
  ///
  /// PUT, and idempotent on the server: marking one that is already marked is
  /// the same request, which is what a double tap sends.
  @PUT('/game/{gameId}/bookmark')
  Future<void> bookmark({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/game/{gameId}/bookmark')
  Future<void> unbookmark({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
