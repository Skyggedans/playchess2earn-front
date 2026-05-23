import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/app/session/token_interceptor.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/application/session_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
Dio authorizedDio(Ref ref) {
  return createDio(
    ref,
    interceptors: [
      TokenInterceptor(
        readAccessToken: () => ref.read(tokenRepositoryProvider).accessToken,
        refreshAccessToken: () async {
          await ref.read(accessTokenStateProvider.notifier).refreshTokens();

          return ref.read(accessTokenStateProvider).value;
        },
        clearSession: () =>
            ref.read(accessTokenStateProvider.notifier).clearTokens(),
      ),
    ],
  );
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
