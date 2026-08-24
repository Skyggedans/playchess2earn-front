import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:retrofit/retrofit.dart';

part 'chat_api.g.dart';

@RestApi()
abstract class ChatApi {
  factory ChatApi(Dio dio, {String baseUrl}) = _ChatApi;

  @GET('/chat/game/{gameId}')
  Future<List<ChatMessageModel>> getGameHistory({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/chat/game/{gameId}/spectators')
  Future<List<ChatMessageModel>> getSpectatorHistory({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Report a message to the Tribunal. Authenticated — reading a room is
  /// public, accusing somebody in it is not.
  @POST('/chat/report')
  Future<void> reportMessage({
    @Body() required ChatReportModel report,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// One page of a direct thread, oldest-first. [before] is epoch ms and
  /// exclusive; omit it for the newest page. Authenticated — somebody's inbox
  /// is never a public read.
  @GET('/messages/conversations/{conversationId}/messages')
  Future<List<ChatMessageModel>> getDirectHistory({
    @Path() required int conversationId,
    @Query('before') int? before,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The arena room's snapshot. Public, like the tournament page it sits on.
  @GET('/chat/tournament/{tournamentId}')
  Future<List<ChatMessageModel>> getTournamentHistory({
    @Path() required String tournamentId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
