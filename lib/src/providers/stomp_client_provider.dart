import 'dart:io';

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
  Map<String, String> headers = {};

  if (authorized) {
    final accessToken = ref.watch(accessTokenStateProvider);

    headers = {
      HttpHeaders.authorizationHeader: accessToken.value ?? '',
    };
  }

  final client = ChanneledStompClient(
    AppConfig.websocketurl,
    headers: headers,
  );

  ref.onDispose(() {
    client.dispose();
  });

  return client;
}

@riverpod
StompClientChannel lobbyChannel(LobbyChannelRef ref) {
  final client = ref.watch(channeledStompClientProvider(authorized: true));
  final channel = client.getChannelFor('/topic/event');

  ref.onDispose(() => channel.sink.close());

  return channel;
}
