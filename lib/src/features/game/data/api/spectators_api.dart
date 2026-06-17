import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';
import 'package:retrofit/retrofit.dart';

part 'spectators_api.g.dart';

@RestApi()
abstract class SpectatorsApi {
  factory SpectatorsApi(Dio dio, {String baseUrl}) = _SpectatorsApi;

  @GET('/spectators/game/{gameId}')
  Future<List<SpectatorModel>> getSpectators({
    @Path() required String gameId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
