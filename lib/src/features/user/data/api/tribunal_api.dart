import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:retrofit/retrofit.dart';

part 'tribunal_api.g.dart';

@RestApi()
abstract class TribunalApi {
  factory TribunalApi(Dio dio, {String baseUrl}) = _TribunalApi;

  @GET('/tribunal/cases')
  Future<List<TribunalCaseModel>> getOpenCases({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/archive/{caseId}')
  Future<TribunalResolvedCaseModel> getArchivedCase({
    @Path() required int caseId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/archive')
  Future<List<TribunalResolvedCaseModel>> getArchive({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/tribunal/count')
  Future<int> getOpenCaseCount({@CancelRequest() CancelToken? cancelToken});

  @GET('/tribunal/moderator/me')
  Future<TribunalModeratorStatusModel> getModeratorStatus({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/cases/{caseId}/vote')
  Future<void> castVote({
    @Path() required int caseId,
    @Body() required CastVoteRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/tribunal/moderator')
  Future<TribunalModeratorStatusModel> becomeModerator({
    @CancelRequest() CancelToken? cancelToken,
  });
}
