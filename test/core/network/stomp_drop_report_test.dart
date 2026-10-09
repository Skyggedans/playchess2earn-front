import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

/// The anonymous client as its provider builds it, off the network
/// (`startConnected: false`) and reporting into [sink].
({ChanneledStompClient client, _RecordingSink sink}) _harness() {
  final sink = _RecordingSink();

  final container = ProviderContainer(
    overrides: [clientErrorSinkProvider.overrideWithValue(sink)],
  );

  addTearDown(container.dispose);

  final provider = channeledStompClientProvider(startConnected: false);

  container.listen(provider, (_, _) {});

  return (client: container.read(provider), sink: sink);
}

void main() {
  test('an unexpected drop is reported as a realtime error from stomp', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugDropSocket();

    expect(h.sink.reports, hasLength(1));

    final report = h.sink.reports.single;

    expect(report.kind, ClientErrorKind.realtime);
    expect(report.source, 'stomp');
    expect(report.message, 'closed');
  });

  test('the ERROR frame that preceded the close is the message', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugReceiveStompError(
      StompFrame(command: 'ERROR', headers: {'message': 'Access is denied'}),
    );
    h.client.debugDropSocket();

    expect(h.sink.reports.single.message, 'Access is denied');
  });

  /// The server closes a revoked session's socket on purpose (EG-537): the
  /// owner is signed out, and nothing went wrong that a report could help with.
  test('a drop the server declared as a revoked session is not reported', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugReceiveStompError(
      StompFrame(
        command: 'ERROR',
        headers: {'message': 'SESSION_REVOKED: this auth session was revoked'},
      ),
    );
    h.client.debugDropSocket();

    expect(h.sink.reports, isEmpty);
  });

  /// The broker closes a connection nothing reached within its TTL — a hidden
  /// tab heart-beats once a minute — and the client takes it straight back
  /// (EG-512): a quiet connection, not a fault a report could help with.
  test('a drop the broker made for the connection\'s silence is not '
      'reported', () {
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

    expect(h.sink.reports, isEmpty);
  });

  test('a socket error keeps both the reason and the error', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.debugFailSocket(Exception('reset by peer'));

    final report = h.sink.reports.single;

    expect(report.message, 'socket error: Exception: reset by peer');
    expect(report.source, 'stomp');
  });

  test('a close the client asked for is not reported', () {
    final h = _harness();

    h.client.debugSimulateConnect();
    h.client.disconnect();
    h.client.debugDropSocket();

    expect(h.sink.reports, isEmpty);
  });

  /// A declared outage refuses the next SEND on a live socket with an ERROR
  /// frame and closes it — a real drop, of every client at once, that the
  /// platform announced. The REST side treats the same code as expected.
  test('a drop the server declared as maintenance is not reported', () {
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

    expect(h.sink.reports, isEmpty);
  });
}
