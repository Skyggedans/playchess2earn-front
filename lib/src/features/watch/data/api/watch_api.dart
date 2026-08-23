import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/watch/data/models/watch_highlights.dart';
import 'package:retrofit/retrofit.dart';

part 'watch_api.g.dart';

@RestApi()
abstract class WatchApi {
  factory WatchApi(Dio dio, {String baseUrl}) = _WatchApi;

  @GET('/games/highlights')
  Future<WatchHighlightsModel> getHighlights({
    @CancelRequest() CancelToken? cancelToken,
  });
}
