import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/tournaments/data/models/tournaments.dart';
import 'package:retrofit/retrofit.dart';

part 'tournaments_api.g.dart';

@RestApi()
abstract class TournamentsApi {
  factory TournamentsApi(Dio dio, {String baseUrl}) = _TournamentsApi;

  /// The lobby schedule for one window.
  ///
  /// [from] and [to] are absolute epoch millis: the client owns the timezone,
  /// so Day, Week and Month are one endpoint rather than three.
  @GET('/tournaments')
  Future<TournamentPageModel> getSchedule({
    @Query('from') required int from,
    @Query('to') required int to,
    @Query('variant') String? variant,
    @Query('speed') String? speed,
    @Query('source') String? source,
    @Query('prizeModel') String? prizeModel,
    @Query('minDurationMins') int? minDurationMins,
    @Query('maxDurationMins') int? maxDurationMins,
    @Query('q') String? query,
    @Query('joinedOnly') bool? joinedOnly,
    @Query('page') int? page,
    @Query('size') int? size,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/calendar')
  Future<List<TournamentDayModel>> getCalendar({
    @Query('from') required int from,
    @Query('to') required int to,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/leaderboard')
  Future<List<TournamentLeaderRowModel>> getLeaderboard({
    @Query('speed') String? speed,
    @Query('limit') int? limit,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The server-owned terms of creating a tournament. Public.
  @GET('/tournaments/config')
  Future<TournamentConfigModel> getConfig({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/record/@me')
  Future<TournamentRecordModel> getRecord({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/by-code/{slug}')
  Future<TournamentByCodeModel> getByCode(
    @Path('slug') String slug, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/{tournamentId}')
  Future<TournamentDetailModel> getTournament(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/{tournamentId}/standings')
  Future<TournamentStandingsPageModel> getStandings(
    @Path('tournamentId') String tournamentId, {
    @Query('q') String? query,
    @Query('page') int? page,
    @Query('size') int? size,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/{tournamentId}/boards')
  Future<List<TournamentBoardModel>> getBoards(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  /// What a sponsor's placement on this tournament is reaching. Public — the
  /// panel says so, and every number in it is already on the page somewhere.
  @GET('/tournaments/{tournamentId}/reach')
  Future<TournamentReachModel> getReach(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tournaments/{tournamentId}/eligibility')
  Future<TournamentEligibilityModel> getEligibility(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments')
  Future<TournamentDetailModel> createTournament(
    @Body() TournamentCreateModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments/{tournamentId}/join')
  Future<TournamentDetailModel> join(
    @Path('tournamentId') String tournamentId,
    @Body() TournamentJoinModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/tournaments/{tournamentId}/join')
  Future<TournamentDetailModel> leave(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The crowd's "who wins?" counts on the boards in play. Public; with a token
  /// each board also carries the viewer's own pick.
  @GET('/tournaments/{tournamentId}/votes')
  Future<List<BoardVoteTallyModel>> getVotes(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The viewer's "who wins?" pick on one board. One per account per board: a
  /// second answers with the first pick.
  @POST('/tournaments/{tournamentId}/boards/{gameId}/vote')
  Future<BoardVoteTallyModel> vote(
    @Path('tournamentId') String tournamentId,
    @Path('gameId') String gameId,
    @Body() Map<String, dynamic> body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  /// A reaction to a running arena; it comes back on the reactions topic.
  @POST('/tournaments/{tournamentId}/reactions')
  Future<void> react(
    @Path('tournamentId') String tournamentId,
    @Body() Map<String, dynamic> body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments/{tournamentId}/remind')
  Future<TournamentDetailModel> remind(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/tournaments/{tournamentId}/remind')
  Future<TournamentDetailModel> forget(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments/{tournamentId}/pause')
  Future<TournamentDetailModel> pause(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments/{tournamentId}/resume')
  Future<TournamentDetailModel> resume(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tournaments/{tournamentId}/cancel')
  Future<TournamentDetailModel> cancelTournament(
    @Path('tournamentId') String tournamentId, {
    @CancelRequest() CancelToken? cancelToken,
  });
}
