import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:retrofit/retrofit.dart';

part 'mission_api.g.dart';

/// The player's side of sponsor missions.
///
/// Separate from `BrandApi` because it is not the brand's workspace: this is a
/// person seeing what they earned. There is no "list every mission" call — the
/// server answers only with what this player is eligible for and has made
/// progress on, which is the anti-farm rule: a farm account must not learn what
/// it is missing.
@RestApi(parser: .FlutterCompute)
abstract class MissionApi {
  factory MissionApi(Dio dio, {String baseUrl}) = _MissionApi;

  @GET('/missions')
  Future<List<MissionClaimModel>> mine({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/missions/claims/{claimId}')
  Future<MissionClaimModel> claim({
    @Path() required int claimId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
