import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';

// `startConnected: false` keeps the client off the network (activate() is never
// called), so these exercise the connection-controller lifecycle in isolation.
ChanneledStompClient _client() =>
    ChanneledStompClient('http://localhost:1234', startConnected: false);

void main() {
  test('a disconnect while active emits false on connectionChanges', () async {
    final client = _client();
    final events = <bool>[];
    final sub = client.connectionChanges.listen(events.add);

    client.debugEmitConnectionState(false);
    await Future<void>.delayed(Duration.zero);

    expect(events, [false]);

    await sub.cancel();
    client.dispose();
  });

  test('a socket that dies without a DISCONNECT frame emits false', () async {
    final client = _client();
    final events = <bool>[];
    final sub = client.connectionChanges.listen(events.add);

    client.debugSimulateConnect();
    // A dropped network never sends DISCONNECT — the transport just closes.
    client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(events, [true, false]);

    await sub.cancel();
    client.dispose();
  });

  test('one lost connection is reported once', () async {
    final client = _client();
    final events = <bool>[];
    final sub = client.connectionChanges.listen(events.add);

    client.debugSimulateConnect();
    // A socket error and the socket closing both land for the same drop.
    client.debugDropSocket();
    client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(events, [true, false]);

    await sub.cancel();
    client.dispose();
  });

  test('nothing is reported for a socket that never connected', () async {
    final client = _client();
    final events = <bool>[];
    final sub = client.connectionChanges.listen(events.add);

    client.debugDropSocket();
    await Future<void>.delayed(Duration.zero);

    expect(events, isEmpty);

    await sub.cancel();
    client.dispose();
  });

  test('a (dis)connect delivered after dispose does not throw', () {
    final client = _client();

    // dispose() closes the connection controller, but the real transport can
    // still fire a late (dis)connect (an async receipt frame). The guard must
    // swallow it instead of throwing "Cannot add new events after calling close".
    client.dispose();

    expect(() => client.debugEmitConnectionState(false), returnsNormally);
    expect(() => client.debugEmitConnectionState(true), returnsNormally);
  });
}
