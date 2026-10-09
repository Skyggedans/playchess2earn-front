import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// A signed-out session that counts how often the socket asks it to refresh,
/// and answers a forced refresh with [refreshedToken].
class _FakeSessionGateway implements SessionGateway {
  int refreshIfExpiredCalls = 0;
  int refreshAccessTokenCalls = 0;
  int clearSessionCalls = 0;
  String? refreshedToken;

  @override
  String? get accessToken => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> refreshAccessToken() async {
    refreshAccessTokenCalls++;

    return refreshedToken;
  }

  @override
  Future<String?> refreshIfExpired() async {
    refreshIfExpiredCalls++;

    return null;
  }

  @override
  Future<void> clearSession() async {
    clearSessionCalls++;
  }
}

/// The authorized client as its provider builds it: no token, so it never
/// touches the network, reporting into [sink] and refreshing via [session].
({
  ChanneledStompClient client,
  _RecordingSink sink,
  _FakeSessionGateway session,
})
_harness() {
  final sink = _RecordingSink();
  final session = _FakeSessionGateway();

  final container = ProviderContainer(
    overrides: [
      clientErrorSinkProvider.overrideWithValue(sink),
      sessionGatewayProvider.overrideWithValue(session),
      sessionAccessTokenProvider.overrideWithValue(null),
    ],
  );

  addTearDown(container.dispose);
  container.listen(authorizedChanneledStompClientProvider, (_, _) {});

  return (
    client: container.read(authorizedChanneledStompClientProvider),
    sink: sink,
    session: session,
  );
}

void main() {
  test('an unexpected drop is reported as a realtime error from stomp', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugDropSocket();

    expect(h.sink.reports, hasLength(1));
    expect(h.sink.reports.single.kind, ClientErrorKind.realtime);
    expect(h.sink.reports.single.source, 'stomp');
  });

  /// On the web a post-connect close arrives as `done`, never as an error, so
  /// the error handler's refresh never ran for an expired token: the socket
  /// reconnected anonymously, was denied its subscriptions and closed again,
  /// every five seconds. The drop is the moment to refresh.
  test('an unexpected drop refreshes an expired token', () async {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(h.session.refreshIfExpiredCalls, 1);
  });

  test('a close the client asked for neither reports nor refreshes', () async {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.disconnect();
    h.client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(h.sink.reports, isEmpty);
    expect(h.session.refreshIfExpiredCalls, 0);
  });

  test('a drop the server declared as maintenance is not reported', () async {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugReceiveStompError(
      StompFrame(
        command: 'ERROR',
        headers: {
          'message':
              'MAINTENANCE: the platform is down for scheduled maintenance',
        },
      ),
    );
    h.client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(h.sink.reports, isEmpty);
    expect(
      h.session.refreshIfExpiredCalls,
      1,
      reason: 'the token question is separate from the report',
    );
  });

  group('a revoked session (EG-537)', () {
    StompFrame revoked() => StompFrame(
      command: 'ERROR',
      headers: {'message': 'SESSION_REVOKED: this auth session was revoked'},
    );

    /// The server says the token's session is revoked: no refresh can revive
    /// it, and the refusal is the moment to sign out, as a 401 the refresh
    /// cannot cure signs out an HTTP request.
    test('forces a refresh, and the refused refresh signs out', () async {
      final h = _harness();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(revoked());
      h.client.debugDropSocket();
      await Future<void>.delayed(Duration.zero);

      expect(h.session.refreshAccessTokenCalls, 1);
      expect(h.session.clearSessionCalls, 1);
      expect(h.sink.reports, isEmpty);
    });

    test('a refused CONNECT does the same', () async {
      final h = _harness();

      h.client.debugReceiveStompError(revoked());
      await Future<void>.delayed(Duration.zero);

      expect(h.session.refreshAccessTokenCalls, 1);
      expect(h.session.clearSessionCalls, 1);
    });

    test('a refresh the server grants keeps the session', () async {
      final h = _harness();

      h.session.refreshedToken = 'fresh';
      h.client.debugReceiveStompError(revoked());
      await Future<void>.delayed(Duration.zero);

      expect(h.session.refreshAccessTokenCalls, 1);
      expect(h.session.clearSessionCalls, 0);
    });
  });

  /// A hidden tab heart-beats once a minute, and the broker closes the quiet
  /// connection with AMQ229014 (EG-512). Nothing is wrong with the session:
  /// no report, no sign-out — but a tab hidden that long may hold an expired
  /// token, so the drop still refreshes one.
  test('a drop the broker made for the connection\'s silence is not '
      'reported and signs nobody out', () async {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugReceiveStompError(
      StompFrame(
        command: 'ERROR',
        headers: {
          'message':
              'AMQ229014: Did not receive data from 172.26.0.8:42962 within '
              'the 30000ms connection TTL. The connection will now be closed.',
        },
      ),
    );
    h.client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(h.sink.reports, isEmpty);
    expect(h.session.refreshAccessTokenCalls, 0);
    expect(h.session.clearSessionCalls, 0);
    expect(h.session.refreshIfExpiredCalls, 1);
  });

  test('any other refusal neither forces a refresh nor signs out', () async {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugReceiveStompError(
      StompFrame(command: 'ERROR', headers: {'message': 'Access is denied'}),
    );
    h.client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(h.session.refreshAccessTokenCalls, 0);
    expect(h.session.clearSessionCalls, 0);
  });

  test('a socket error still refreshes, as before', () async {
    final h = _harness();

    h.client.debugFailSocket(Exception('refused'));
    await Future<void>.delayed(Duration.zero);

    expect(h.session.refreshIfExpiredCalls, 1);
    expect(
      h.sink.reports,
      isEmpty,
      reason: 'a connection that never came up is not a drop',
    );
  });
}
