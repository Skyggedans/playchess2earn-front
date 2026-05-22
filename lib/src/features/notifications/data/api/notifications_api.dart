import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'notifications_api.g.dart';

@RestApi()
abstract class NotificationsApi {
  factory NotificationsApi(Dio dio, {String baseUrl}) = _NotificationsApi;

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
