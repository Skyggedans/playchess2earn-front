import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stomp.g.dart';

@riverpod
ChanneledStompClient channeledStompClient(
  Ref ref, {
  String? token,
  bool startConnected = true,
}) {
  final Map<String, dynamic> queryParams = {};

  if (token != null) {
    queryParams['token'] = token;
  }

  final uri = Uri.parse(
    AppConfig.websocketurl,
  ).replace(queryParameters: queryParams);

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: startConnected,
  );

  ref.onDispose(() {
    client.dispose();
  });

  return client;
}

@riverpod
StompClientChannel stompChannel(
  Ref ref,
  String destination, {
  String? token,
  bool startConnected = true,
  bool subscribe = true,
  String key = '',
}) {
  final client = ref.watch(
    channeledStompClientProvider(token: token, startConnected: startConnected),
  );

  final channel = client.getChannelFor(
    destination,
    subscribe: subscribe,
    key: key,
  );

  ref.onDispose(() => channel.sink.close());

  return channel;
}
