import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:retrofit/retrofit.dart';

part 'notifications_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class NotificationsApi {
  factory NotificationsApi(Dio dio, {String baseUrl}) = _NotificationsApi;

  /// The inbox feed: read and unread together, newest first.
  ///
  /// Separate from the STOMP stream, which only ever carries what is
  /// outstanding — read notifications reach the client through here.
  @GET('/notification')
  Future<NotificationsResponse> getNotifications({
    @Query('page') int? page,
    @Query('size') int? size,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The bell badge count: unread rows across the whole inbox, not just the
  /// page the client happens to hold.
  @GET('/notification/unread-count')
  Future<UnreadCountModel> getUnreadCount({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/notification/{id}/read')
  Future<void> markRead({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/notification/read-all')
  Future<void> markAllRead({@CancelRequest() CancelToken? cancelToken});

  @PUT('/notification/{id}/accept')
  Future<void> acceptNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/notification/{id}/decline')
  Future<void> declineNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/notification/{id}')
  Future<void> deleteNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/notification')
  Future<void> clearAllNotifications({
    @CancelRequest() CancelToken? cancelToken,
  });
}
