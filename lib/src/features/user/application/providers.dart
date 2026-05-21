import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/datasources/user_remote_datasource.dart';
import 'package:playchess2earn/src/features/user/data/repositories/user_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return UserRepositoryImpl(
    remoteDataSource: UserRemoteDataSource(
      ref.read(restClientProvider()),
      cancelToken: cancelToken,
    ),
    authorizedRemoteDataSource: UserRemoteDataSource(
      ref.read(restClientProvider(authorized: true)),
      cancelToken: cancelToken,
    ),
  );
}
