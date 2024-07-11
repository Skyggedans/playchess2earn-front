import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stomp.g.dart';

@riverpod
ChanneledStompClient channeledStompClient(
  ChanneledStompClientRef ref, {
  bool authorized = false,
}) {
  final Map<String, dynamic> queryParams = {};
  bool startConnected = true;

  if (authorized) {
    final accessToken = ref.watch(accessTokenStateProvider);

    if (accessToken.hasValue) {
      queryParams['token'] = accessToken.value;
    } else {
      startConnected = false;
    }
  }

  final uri =
      Uri.parse(AppConfig.websocketurl).replace(queryParameters: queryParams);

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: startConnected,
    onWebSocketError: (error) async {
      if (!authorized) {
        return;
      }

      final accessToken = ref.read(accessTokenStateProvider);

      if (!accessToken.hasError &&
          accessToken.hasValue &&
          JwtDecoder.isExpired(accessToken.value!)) {
        await ref.read(accessTokenStateProvider.notifier).refreshTokens();
      }
    },
  );

  ref.onDispose(() {
    client.dispose();
  });

  return client;
}

@riverpod
StompClientChannel lobbyChannel(LobbyChannelRef ref) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/lobby');

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel lobbyFilterChannel(LobbyFilterChannelRef ref, String topic) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor(topic);

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel gameStateChannel(GameStateChannelRef ref, String id) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/game/$id');

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel gameMoveChannel(GameMoveChannelRef ref, String id) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/game/move/$id');

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel gameErrorChannel(GameErrorChannelRef ref, String id) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/game/error/$id');

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel notificationsChannel(NotificationsChannelRef ref, int id) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/notifications/$id');

  ref.onDispose(() => channel.sink.close());

  return channel;
}

@riverpod
StompClientChannel runningGamesChannel(RunningGamesChannelRef ref, int id) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/running/$id');

  ref.onDispose(() => channel.sink.close());

  return channel;
}
