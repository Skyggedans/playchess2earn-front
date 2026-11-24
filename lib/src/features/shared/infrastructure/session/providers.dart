import 'dart:async';

import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/core/network/session/token_interceptor.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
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
  final sink = ref.read(clientErrorSinkProvider);

  final uri = Uri.parse(
    AppConfig.websocketurl,
  ).replace(queryParameters: accessToken != null ? {'token': accessToken} : {});

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: accessToken != null,
    onWebSocketError: (error) async {
      await session.refreshIfExpired();
    },
    // The server checks the token at the handshake only, and on the web a
    // post-connect close arrives as `done`, never as an error — so the
    // handler above never ran for a token that expired mid-session: the
    // socket reconnected anonymously, was denied its subscriptions, and was
    // closed again, every five seconds. A drop is the moment to refresh; a
    // new token rebuilds this provider with it in the URL.
    onUnexpectedDrop: (reason, error) {
      reportStompDrop(sink, reason, error);
      unawaited(session.refreshIfExpired());
    },
    onSessionRevoked: () => unawaited(_endRevokedSession(session)),
  );

  ref.onDispose(client.dispose);

  return client;
}

/// The server closed the socket because the token's auth session is revoked
/// (EG-537). A refresh is the session's last word: refused, the session is
/// over and its tokens go, as they do when a refresh cannot cure an HTTP 401.
/// The tokens gone, the client is rebuilt signed out and stops reconnecting.
Future<void> _endRevokedSession(SessionGateway session) async {
  try {
    final token = await session.refreshAccessToken();

    if (token == null) await session.clearSession();
  } on SessionRefreshUnavailable {
    // No verdict (EG-710): the next reconnect asks again.
  }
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

/// A topic the server lets anyone SUBSCRIBE to — the lobby, the players
/// presence ticker, live games, a game, an arena scoreboard — on whichever
/// socket the viewer actually has (EG-826).
///
/// Signed in, it is the authorized socket: the backend derives presence from
/// that session, and one socket is cheaper than two. Signed out, the authorized
/// client never connects at all, so a guest following a public topic there
/// heard nothing until a reload; it rides the anonymous socket instead.
/// Signing in or out rebuilds this, which closes the old channel (an
/// UNSUBSCRIBE) before the new one subscribes, so a topic is never followed on
/// both sockets at once.
///
/// Only for the topics the server allow-lists for anonymous SUBSCRIBE: any
/// other destination gets an ERROR frame that closes the guest's whole socket.
@riverpod
StompClientChannel publicStompChannel(Ref ref, String destination) {
  // The whole token, not a select on its presence: a refresh rebuilds the
  // authorized client anyway, and this has to follow it to the new one.
  final isSignedIn = ref.watch(sessionAccessTokenProvider) != null;

  final client = isSignedIn
      ? ref.watch(authorizedChanneledStompClientProvider)
      : ref.watch(channeledStompClientProvider());

  final channel = client.getChannelFor(destination);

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

/// Whether the realtime layer as a whole is up.
///
/// Two sockets carry a live game — the anonymous one the game topic rides on
/// ([channeledStompClientProvider]) and the authorized one that sends moves —
/// and losing either one means the player is no longer really at the table, so
/// this is the signal the game UI reacts to rather than one client's view.
@riverpod
Stream<bool> realtimeConnection(Ref ref) {
  final anonymous = ref.watch(channeledStompClientProvider());
  final authorized = ref.watch(authorizedChanneledStompClientProvider);

  final controller = StreamController<bool>();
  var isAnonymousUp = anonymous.isConnected;
  var isAuthorizedUp = authorized.isConnected;

  void emit() => controller.add(isAnonymousUp && isAuthorizedUp);

  final subscriptions = [
    anonymous.connectionChanges.listen((isUp) {
      isAnonymousUp = isUp;

      emit();
    }),
    authorized.connectionChanges.listen((isUp) {
      isAuthorizedUp = isUp;

      emit();
    }),
  ];

  ref.onDispose(() {
    for (final subscription in subscriptions) {
      subscription.cancel();
    }

    controller.close();
  });

  emit();

  return controller.stream;
}
