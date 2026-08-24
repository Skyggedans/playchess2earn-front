import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/messages/data/models/messages.dart';
import 'package:retrofit/retrofit.dart';

part 'messages_api.g.dart';

/// The inbox side of direct messages. Sending rides STOMP, like every room.
@RestApi()
abstract class MessagesApi {
  factory MessagesApi(Dio dio, {String baseUrl}) = _MessagesApi;

  @GET('/messages/conversations')
  Future<List<ConversationSummaryModel>> getConversations({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Find or open the thread with one player — what the profile button calls.
  @POST('/messages/conversations')
  Future<ConversationModel> openConversation({
    @Body() required OpenConversationRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/messages/conversations/{conversationId}/read')
  Future<void> markRead({
    @Path() required int conversationId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/messages/unread-count')
  Future<UnreadMessagesModel> getUnreadCount({
    @CancelRequest() CancelToken? cancelToken,
  });
}
