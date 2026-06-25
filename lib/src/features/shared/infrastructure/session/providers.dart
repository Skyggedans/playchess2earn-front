import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/session/token_interceptor.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
Dio authorizedDio(Ref ref) {
  final session = ref.watch(sessionGatewayProvider);

  return createDio(
    ref,
    interceptors: [
      TokenInterceptor(
        readAccessToken: session.readAccessToken,
        refreshAccessToken: session.refreshAccessToken,
        clearSession: session.clearSession,
      ),
    ],
  );
}

@riverpod
ChanneledStompClient authorizedChanneledStompClient(Ref ref) {
  final session = ref.watch(sessionGatewayProvider);
  final accessToken = ref.watch(sessionAccessTokenProvider);

  final uri = Uri.parse(
    AppConfig.websocketurl,
  ).replace(queryParameters: accessToken != null ? {'token': accessToken} : {});

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: accessToken != null,
    onWebSocketError: (error) async {
      await session.refreshIfExpired();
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
