import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/reputation.dart';
import 'package:retrofit/retrofit.dart';

part 'reputation_api.g.dart';

@RestApi()
abstract class ReputationApi {
  factory ReputationApi(Dio dio, {String baseUrl}) = _ReputationApi;

  @GET('/user/{userId}/reputation')
  Future<ReputationModel> getReputation({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{userId}/reputation/events')
  Future<List<ReputationEventModel>> getEvents({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
