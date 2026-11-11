import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/block.dart';
import 'package:retrofit/retrofit.dart';

part 'blocks_api.g.dart';

/// The signed-in player's block list (EG-734). Every route is their own.
@RestApi()
abstract class BlocksApi {
  factory BlocksApi(Dio dio, {String baseUrl}) = _BlocksApi;

  @GET('/blocks')
  Future<List<BlockedUserModel>> blocked({
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Idempotent on the server: blocking somebody already blocked is the same
  /// request, which is what a double tap sends.
  @POST('/blocks/{userId}')
  Future<void> block({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/blocks/{userId}')
  Future<void> unblock({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
