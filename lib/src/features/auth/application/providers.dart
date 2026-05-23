import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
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
class AccessTokenState extends _$AccessTokenState {
  Future<void> persistTokens(String accessToken, {String? refreshToken}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepo.setAccessToken(accessToken);

      if (refreshToken != null) {
        await _tokenRepo.setRefreshToken(refreshToken);
      }

      return accessToken;
    });
  }

  Future<void> clearTokens() async {
    final accessToken = await _tokenRepo.accessToken;
    final refreshToken = await _tokenRepo.refreshToken;

    if (accessToken == null || refreshToken == null) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepo.clearAllTokens();

      return null;
    });
  }

  Future<void> refreshTokens() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      try {
        return await ref.read(refreshTokensUseCaseProvider).call();
      } catch (error, stackTrace) {
        ref.read(talkerProvider).handle(error, stackTrace);
        return null;
      }
    });
  }

  TokenRepository get _tokenRepo => ref.read(tokenRepositoryProvider);

  @override
  FutureOr<String?> build() async {
    return await _tokenRepo.accessToken;
  }
}

@riverpod
ChanneledStompClient authorizedChanneledStompClient(Ref ref) {
  final accessTokenAsync = ref.watch(accessTokenStateProvider);
  final accessToken = accessTokenAsync.hasValue ? accessTokenAsync.value : null;
  final uri = Uri.parse(
    AppConfig.websocketurl,
  ).replace(queryParameters: accessToken != null ? {'token': accessToken} : {});

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: accessToken != null,
    onWebSocketError: (error) async {
      final accessToken = ref.read(accessTokenStateProvider);

      if (!accessToken.hasError &&
          accessToken.hasValue &&
          accessToken.value != null &&
          JwtDecoder.isExpired(accessToken.value!)) {
        await ref.read(accessTokenStateProvider.notifier).refreshTokens();
      }
    },
  );

  ref.onDispose(client.dispose);

  return client;
}

@riverpod
StompClientChannel authorizedStompChannel(
  Ref ref,
  String destination, {
  bool subscribe = true,
}) {
  final client = ref.watch(authorizedChanneledStompClientProvider);
  final channel = client.getChannelFor(destination, subscribe: subscribe);

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel sessionStompChannel(Ref ref, String destination) {
  final accessTokenAsync = ref.watch(accessTokenStateProvider);

  if (!accessTokenAsync.hasValue) {
    return ref.watch(stompChannelProvider(destination, startConnected: false));
  }

  final accessToken = accessTokenAsync.value;

  if (accessToken == null) {
    return ref.watch(stompChannelProvider(destination));
  }

  return ref.watch(authorizedStompChannelProvider(destination));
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
