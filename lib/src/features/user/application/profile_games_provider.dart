import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/profile_games_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_game_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_games_provider.g.dart';

/// A profile user's finished-game history, newest first. The `/game/**`
/// endpoints require auth, so this uses the authorized Dio.
@riverpod
Future<List<ProfileGame>> profileGames(Ref ref, int userId) async {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  final api = ProfileGamesApi(
    ref.read(authorizedDioProvider),
    baseUrl: AppConfig.baseurl,
  );

  final models = await api.getUserGames(
    userId: userId,
    cancelToken: cancelToken,
  );

  return models.map(profileGameModelToEntity).toList();
}
