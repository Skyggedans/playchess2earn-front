import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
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

  // Read once, as the hooks do: the sink lives as long as the process, and a
  // socket callback is no place to reach for a ref that may already be gone.
  final sink = ref.read(clientErrorSinkProvider);

  final client = ChanneledStompClient(
    uri.toString(),
    startConnected: startConnected,
    onUnexpectedDrop: (reason, error) => reportStompDrop(sink, reason, error),
  );

  ref.onDispose(() {
    client.dispose();
  });

  return client;
}

/// Reports a connection lost without asking — one shape for both socket
/// owners, so the anonymous and the authorized client's drops group under the
/// same fingerprints.
///
/// With a socket error the reason is the headline and the error follows;
/// without one the reason is all there is (the ERROR frame's message, or
/// `closed`). A drop the server declared as maintenance — its ERROR frame
/// carries the same code the REST side stamps on its 503 — is the platform
/// going down on purpose, one drop per client at once, and not reported: a
/// move is often the first thing the wall refuses, before any request has
/// told the maintenance signal. Nor is a drop the server declared as a revoked
/// auth session: the owner is being signed out, and nothing went wrong that a
/// report could help with (EG-537). Nor one the broker made for the
/// connection's silence: a hidden tab heart-beats once a minute, and the
/// client takes the connection straight back (EG-512).
void reportStompDrop(ClientErrorSink sink, String reason, Object? error) {
  if (reason.startsWith(maintenanceErrorCode) ||
      reason.startsWith(sessionRevokedErrorCode) ||
      reason.startsWith(brokerTtlErrorCode)) {
    return;
  }

  sink.report(
    error == null
        ? ClientErrorReport.fromError(.realtime, reason, null, source: 'stomp')
        : ClientErrorReport.fromError(
            .realtime,
            error,
            null,
            source: 'stomp',
            message: reason,
          ),
  );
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
