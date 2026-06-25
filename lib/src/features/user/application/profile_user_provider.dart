import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/api/user_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_user_provider.g.dart';

/// The real user behind a visited profile, fetched by nickname
/// (`GET /user/{nickname}`, a public endpoint).
@riverpod
Future<User> profileUser(Ref ref, String nickname) async {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  final api = UserApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl);

  final model = await api.getUserByNickname(
    nickname: nickname,
    cancelToken: cancelToken,
  );

  return userModelToUser(model);
}
