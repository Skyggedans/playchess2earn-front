import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/models/complaint.dart';
import 'package:retrofit/retrofit.dart';

part 'complaint_api.g.dart';

@RestApi()
abstract class ComplaintApi {
  factory ComplaintApi(Dio dio, {String baseUrl}) = _ComplaintApi;

  @POST('/complaint')
  Future<void> create({
    @Body() required ComplaintCreateModel request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
