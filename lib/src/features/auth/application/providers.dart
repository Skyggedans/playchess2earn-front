import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/token_local_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/token_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/refresh_tokens.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_out.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_up_with_password.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
TokenRepository tokenRepository(Ref ref) {
  return TokenRepositoryImpl(
    TokenLocalDataSource(ref.read(secureStorageProvider)),
  );
}

@riverpod
SignInRepository signInRepository(Ref ref) {
  return SignInRepositoryImpl(
    AuthRemoteDataSource(
      AuthApi(ref.read(dioProvider()), baseUrl: AppConfig.baseurl),
    ),
  );
}

@riverpod
GoogleSignInRepository googleSignInRepository(Ref ref) {
  return GoogleSignInRepositoryImpl(GoogleSignInDataSource());
}

@riverpod
SignInWithPasswordUseCase signInWithPasswordUseCase(Ref ref) {
  return SignInWithPasswordUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
SignInWithGoogleUseCase signInWithGoogleUseCase(Ref ref) {
  return SignInWithGoogleUseCase(
    googleSignInRepository: ref.read(googleSignInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
SignUpWithPasswordUseCase signUpWithPasswordUseCase(Ref ref) {
  return SignUpWithPasswordUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
SignOutUseCase signOutUseCase(Ref ref) {
  return SignOutUseCase(tokenRepository: ref.read(tokenRepositoryProvider));
}

@riverpod
RefreshTokensUseCase refreshTokensUseCase(Ref ref) {
  return RefreshTokensUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    isTokenExpired: JwtDecoder.isExpired,
  );
}
