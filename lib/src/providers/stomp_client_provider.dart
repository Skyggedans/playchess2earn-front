import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stomp_client_provider.g.dart';

@riverpod
ChanneledStompClient channeledStompClient(
  ChanneledStompClientRef ref, {
  bool authorized = false,
}) {
  final Map<String, dynamic> queryParams = {};

  if (authorized) {
    final accessToken = ref.watch(accessTokenStateProvider);

    assert(!accessToken.hasError, 'No access token');

    if (accessToken.hasValue) {
      queryParams['token'] = accessToken.value;
    }
  }

  final uri =
      Uri.parse(AppConfig.websocketurl).replace(queryParameters: queryParams);

  final client = ChanneledStompClient(uri.toString());

  ref.onDispose(() {
    client.dispose();
  });

  return client;
}

@riverpod
StompClientChannel lobbyChannel(LobbyChannelRef ref) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/game');

  ref.onDispose(() => channel.sink.close());

  return channel;
}
