import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/user_api.dart';
import 'package:playchess2earn/src/features/user/data/datasources/user_remote_datasource.dart';
import 'package:playchess2earn/src/features/user/data/repositories/user_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Concrete `UserRepository` for the user feature. The composition root
/// overrides `shared/application/userRepositoryProvider` to delegate here.
@Riverpod(keepAlive: true)
UserRepository userUserRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return UserRepositoryImpl(
    remoteDataSource: UserRemoteDataSource(
      UserApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
    authorizedRemoteDataSource: UserRemoteDataSource(
      UserApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
  );
}
