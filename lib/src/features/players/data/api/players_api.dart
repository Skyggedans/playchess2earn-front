import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/players/data/models/players_top_earners.dart';
import 'package:retrofit/retrofit.dart';

part 'players_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class PlayersApi {
  factory PlayersApi(Dio dio, {String baseUrl}) = _PlayersApi;

  @GET('/players')
  Future<PlayersResponse> getPlayers({
    @Query('page') int? page,
    @Query('size') int? size,
    @Query('sort') String? sort,
    @Query('ratingMin') int? ratingMin,
    @Query('ratingMax') int? ratingMax,
    @Query('country') String? country,
    @Query('search') String? search,
    @Query('status') String? status,
    @Query('titles') List<String>? titles,
    @Query('speeds') List<String>? speeds,
    @Query('stakes') List<String>? stakes,
    @Query('category') String? category,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/players/stats')
  Future<PlayersStatsModel> stats({@CancelRequest() CancelToken? cancelToken});

  @GET('/players/top-earners')
  Future<PlayersTopEarnersModel> topEarners({
    @CancelRequest() CancelToken? cancelToken,
  });
}
