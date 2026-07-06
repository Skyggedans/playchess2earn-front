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

/// Whether the authorized realtime (STOMP) session is up. The backend derives
/// online presence from this session, so presence-reflecting data (e.g. the
/// players leaderboard) should refetch when it flips.
@riverpod
Stream<bool> stompConnection(Ref ref) async* {
  final client = ref.watch(authorizedChanneledStompClientProvider);

  yield client.isConnected;

  await for (final isConnected in client.connectionChanges) {
    if (isConnected) {
      // The backend registers presence from its own connect event, which can
      // land moments after the client sees CONNECTED — give it a beat so
      // consumers refetching on this signal observe the registered state.
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }

    yield isConnected;
  }
}

/// [stompConnection] as a plain bool (false while still connecting), notifying
/// dependents only when the state actually flips.
@riverpod
bool isStompConnected(Ref ref) =>
    ref.watch(stompConnectionProvider).value ?? false;
