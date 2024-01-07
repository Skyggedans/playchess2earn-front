import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/api_provider.dart';

class GameRepository {
  GameRepository(this.ref) {
    ref.onDispose(() => _cancelToken.cancel());
  }

  final Ref ref;

  final _cancelToken = CancelToken();

  RestClient get restClient => ref.read(restClientProvider(authorized: false));

  RestClient get restClientAuthorized =>
      ref.read(restClientProvider(authorized: true));

  Future<Game> getById(String id) async {
    final response = await restClient.getGameById(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }
}
