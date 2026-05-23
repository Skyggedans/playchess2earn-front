import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_up_with_password.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'session_providers.dart';

export 'session_providers.dart';

part 'providers.g.dart';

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
