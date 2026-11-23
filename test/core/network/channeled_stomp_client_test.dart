import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

// `startConnected: false` keeps the client off the network (activate() is never
// called), so these exercise the connection-controller lifecycle in isolation.
ChanneledStompClient _client() =>
    ChanneledStompClient('http://localhost:1234', startConnected: false);

/// A client that records every drop it did not ask for, as (reason, error).
({ChanneledStompClient client, List<(String, Object?)> drops}) _watched() {
  final drops = <(String, Object?)>[];

  final client = ChanneledStompClient(
    'http://localhost:1234',
    startConnected: false,
    onUnexpectedDrop: (reason, error) => drops.add((reason, error)),
  );

  return (client: client, drops: drops);
}

/// The package's client with a transport the test controls: activating and
/// deactivating touch no network, and [isConnected] is whatever the test says
/// — the package's own answer is only ever true with a socket behind it.
/// Activations are counted, subscriptions recorded by destination and every
/// UNSUBSCRIBE by the id the SUBSCRIBE was given — the frame the server answers
/// with an ERROR, closing the socket, when it names an id it does not hold.
class _FakeStompClient extends StompClient {
  _FakeStompClient({required super.config});

  bool isConnected = false;
  bool isActivated = false;
  int activations = 0;
  final List<String> subscriptions = [];
  final List<String> unsubscriptions = [];

  @override
  bool get connected => isConnected;

  @override
  bool get isActive => isActivated;

  @override
  void activate() {
    isActivated = true;
    activations++;
  }

  @override
  void deactivate() => isActivated = false;

  @override
  StompUnsubscribe subscribe({
    required String destination,
    required StompFrameCallback callback,
    Map<String, String>? headers,
  }) {
    final id = 'sub-${subscriptions.length}';

    subscriptions.add(destination);
    _live[id] = (destination, callback);

    return ({Map<String, String>? unsubscribeHeaders}) {
      unsubscriptions.add(id);
      _live.remove(id);
    };
  }

  /// The subscriptions still held, by id: what a MESSAGE reaches.
  final Map<String, (String, StompFrameCallback)> _live = {};

  /// A MESSAGE carrying [body] on [destination], to every subscription still
  /// held there.
  void publish(String destination, String body) => _live.values
      .where((live) => live.$1 == destination)
      .toList()
      .forEach((live) => live.$2(StompFrame(command: 'MESSAGE', body: body)));
}

/// A watched client over a [_FakeStompClient], so `reconnectNow()` can be
/// called and the transport can read as connected.
({
  ChanneledStompClient client,
  List<(String, Object?)> drops,
  _FakeStompClient transport,
})
_faked() {
  final drops = <(String, Object?)>[];
  late final _FakeStompClient transport;

  final client = ChanneledStompClient(
    'http://localhost:1234',
    startConnected: false,
    onUnexpectedDrop: (reason, error) => drops.add((reason, error)),
    debugCreateClient: (config) => transport = _FakeStompClient(config: config),
  );

  return (client: client, drops: drops, transport: transport);
}

StompFrame _errorFrame(String message) =>
    StompFrame(command: 'ERROR', headers: {'message': message});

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

  group('onUnexpectedDrop', () {
    test('a socket that dies under a live connection is reported once', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      // A socket error and the socket closing both land for the same drop.
      h.client.debugDropSocket();
      h.client.debugDropSocket();

      expect(h.drops, [('closed', null)]);

      h.client.dispose();
    });

    /// A refused CONNECT (a declared outage, a dead backend) closes the socket
    /// too; only losing a connection that was actually up is an incident.
    test('a socket that never connected is not a drop', () {
      final h = _watched();

      h.client.debugDropSocket();

      expect(h.drops, isEmpty);

      h.client.dispose();
    });

    test('a socket error carries the error and says so', () {
      final h = _watched();
      final error = Exception('reset by peer');

      h.client.debugSimulateConnect();
      h.client.debugFailSocket(error);

      expect(h.drops, [('socket error', error)]);

      h.client.dispose();
    });

    test('the caller-supplied socket error handler still runs', () {
      final seen = <Object?>[];

      final client = ChanneledStompClient(
        'http://localhost:1234',
        startConnected: false,
        onWebSocketError: seen.add,
      );

      final error = Exception('reset by peer');

      client.debugFailSocket(error);

      expect(seen, [error]);

      client.dispose();
    });

    // disconnect() deactivates a client that never had a transport — a no-op
    // for the package, so nothing here touches the network.
    test('a close the client asked for is not a drop', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.disconnect();
      h.client.debugDropSocket();

      expect(h.drops, isEmpty);

      h.client.dispose();
    });

    test('dispose is a close the client asked for', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.dispose();
      h.client.debugDropSocket();

      expect(h.drops, isEmpty);
    });

    test('a connection after an asked-for close is watched again', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.disconnect();
      h.client.debugDropSocket();
      h.client.debugSimulateConnect();
      h.client.debugDropSocket();

      expect(h.drops, [('closed', null)]);

      h.client.dispose();
    });

    /// The server answers an ERROR frame by closing the socket, so the frame
    /// and the close are one incident: one call, with the frame's words.
    test('a STOMP ERROR frame lends its message to the close that follows', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(_errorFrame('Access is denied'));
      h.client.debugDropSocket();

      expect(h.drops, [('Access is denied', null)]);

      h.client.dispose();
    });

    test('an ERROR frame without a message header falls back to the body', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(
        StompFrame(command: 'ERROR', body: 'Session closed'),
      );
      h.client.debugDropSocket();

      expect(h.drops, [('Session closed', null)]);

      h.client.dispose();
    });

    test('the ERROR message is forgotten on the next connection', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(_errorFrame('Access is denied'));
      h.client.debugDropSocket();
      h.client.debugSimulateConnect();
      h.client.debugDropSocket();

      expect(h.drops, [('Access is denied', null), ('closed', null)]);

      h.client.dispose();
    });

    /// A DISCONNECT receipt for a handler that is already gone is how the
    /// package reports a clean close; with no live transport it is a close.
    test('a DISCONNECT receipt for a dead handler is a close', () {
      final h = _watched();

      h.client.debugSimulateConnect();
      h.client.debugReceiveDisconnect();

      expect(h.drops, [('closed', null)]);

      h.client.dispose();
    });
  });

  /// reconnectNow() replaces the handler, and the package hands every handler
  /// the same callbacks: on a slow network the old one's receipt and close can
  /// land after the new handshake. Neither is a drop of the connection that is
  /// up.
  group('a handler reconnectNow() replaced', () {
    test('its DISCONNECT receipt after the new handshake is ignored', () {
      final h = _faked();

      h.client.debugSimulateConnect();
      h.client.reconnectNow();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugReceiveDisconnect();

      expect(h.drops, isEmpty);

      h.client.dispose();
    });

    test('its socket closing after the new handshake is ignored', () async {
      final h = _faked();
      final events = <bool>[];
      final sub = h.client.connectionChanges.listen(events.add);

      h.client.debugSimulateConnect();
      h.client.reconnectNow();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugReceiveDisconnect();
      h.client.debugSocketDone();
      await Future<void>.delayed(Duration.zero);

      expect(h.drops, isEmpty);
      expect(events, [true, true], reason: 'the new connection stays up');

      await sub.cancel();
      h.client.dispose();
    });

    /// The package marks a handler not-connected only after the done callback
    /// returns, so a live handler's close reads as connected at the callback
    /// and as gone a microtask later — which is when it is looked at.
    test('a live handler closing is still a drop', () async {
      final h = _faked();

      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugSocketDone();
      h.transport.isConnected = false;
      await Future<void>.delayed(Duration.zero);

      expect(h.drops, [('closed', null)]);

      h.client.dispose();
    });

    test(
      'a live handler closing after an ERROR frame keeps its words',
      () async {
        final h = _faked();

        h.client.debugSimulateConnect();
        h.transport.isConnected = true;
        h.client.debugReceiveStompError(_errorFrame('Access is denied'));
        h.client.debugSocketDone();
        h.transport.isConnected = false;
        await Future<void>.delayed(Duration.zero);

        expect(h.drops, [('Access is denied', null)]);

        h.client.dispose();
      },
    );
  });

  /// The broker closes a connection that nothing reached within its TTL with
  /// an ERROR naming AMQ229014 (EG-512). Under the relay only heart-beats keep
  /// a player's broker connection alive — moves go to /app and never touch it
  /// — and a hidden tab heart-beats once a minute. The connection was fine,
  /// only quiet: the client takes it straight back, instead of waiting out
  /// [ChanneledStompClient.reconnectDelay] while the server's grace runs.
  group('a connection the broker closed for its silence', () {
    const ttlMessage =
        'AMQ229014: Did not receive data from 172.26.0.8:42962 within the '
        '30000ms connection TTL. The connection will now be closed.';

    test('reconnects at once', () async {
      final h = _faked();

      h.client.connect();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugReceiveStompError(_errorFrame(ttlMessage));
      h.client.debugSocketDone();
      h.transport.isConnected = false;
      await Future<void>.delayed(Duration.zero);

      expect(h.transport.activations, 2);

      h.client.dispose();
    });

    test('subscribes every channel again on the new connection', () async {
      final h = _faked();

      h.client.connect();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.getChannelFor('/topic/game/g1');
      h.client.debugReceiveStompError(_errorFrame(ttlMessage));
      h.client.debugSocketDone();
      h.transport.isConnected = false;
      await Future<void>.delayed(Duration.zero);
      h.client.debugSimulateConnect();

      expect(h.transport.subscriptions, [
        '/topic/game/g1',
        '/topic/game/g1/errors',
        '/topic/game/g1',
        '/topic/game/g1/errors',
      ]);

      h.client.dispose();
    });

    /// The owner still hears of the drop: the authorized client refreshes an
    /// expired token on it, and a tab hidden that long may hold one.
    test('is still a drop, with the broker\'s words', () async {
      final h = _faked();

      h.client.connect();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugReceiveStompError(_errorFrame(ttlMessage));
      h.client.debugSocketDone();
      h.transport.isConnected = false;
      await Future<void>.delayed(Duration.zero);

      expect(h.drops, [(ttlMessage, null)]);

      h.client.dispose();
    });

    test('signs nobody out', () {
      final revoked = <String>[];

      final client = ChanneledStompClient(
        'http://localhost:1234',
        startConnected: false,
        onSessionRevoked: () => revoked.add('revoked'),
      );

      client.debugSimulateConnect();
      client.debugReceiveStompError(_errorFrame(ttlMessage));
      client.debugDropSocket();

      expect(revoked, isEmpty);

      client.dispose();
    });

    test('any other ERROR leaves the retry to the package', () async {
      final h = _faked();

      h.client.connect();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.debugReceiveStompError(_errorFrame('Access is denied'));
      h.client.debugSocketDone();
      h.transport.isConnected = false;
      await Future<void>.delayed(Duration.zero);

      expect(h.transport.activations, 1);

      h.client.dispose();
    });

    /// The package retries only a client it was told to keep connected; one
    /// never started has no retry to bring forward.
    test('a client never started is left alone', () async {
      final h = _faked();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(_errorFrame(ttlMessage));
      h.client.debugSocketDone();
      await Future<void>.delayed(Duration.zero);

      expect(h.transport.activations, 0);

      h.client.dispose();
    });
  });

  /// A revoked auth session is the server's verdict on the token, not trouble
  /// with the connection (EG-537): reconnecting with the same token would only
  /// be refused again, every five seconds, for as long as the token lasts. The
  /// owner is told at once, whether the ERROR closed a connection or refused
  /// one being opened.
  group('onSessionRevoked', () {
    ({ChanneledStompClient client, List<String> revoked}) revokable() {
      final revoked = <String>[];

      final client = ChanneledStompClient(
        'http://localhost:1234',
        startConnected: false,
        onSessionRevoked: () => revoked.add('revoked'),
      );

      return (client: client, revoked: revoked);
    }

    const revokedMessage = 'SESSION_REVOKED: this auth session was revoked';

    test('an ERROR naming a revoked session calls it on a live connection', () {
      final h = revokable();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(_errorFrame(revokedMessage));

      expect(h.revoked, hasLength(1));

      h.client.dispose();
    });

    test('an ERROR refusing the CONNECT calls it too', () {
      final h = revokable();

      h.client.debugReceiveStompError(_errorFrame(revokedMessage));

      expect(h.revoked, hasLength(1));

      h.client.dispose();
    });

    test('any other ERROR does not call it', () {
      final h = revokable();

      h.client.debugSimulateConnect();
      h.client.debugReceiveStompError(_errorFrame('Access is denied'));
      h.client.debugReceiveStompError(
        _errorFrame(
          'MAINTENANCE: the platform is down for scheduled maintenance',
        ),
      );

      expect(h.revoked, isEmpty);

      h.client.dispose();
    });
  });

  /// The server answers an UNSUBSCRIBE naming an id it does not hold with an
  /// ERROR frame, and an ERROR frame closes the whole socket: every feed on it
  /// drops until the reconnect (EG-797). So each subscription is taken back
  /// once, by the connection that made it, and never again.
  group('a subscription is taken back once', () {
    ({ChanneledStompClient client, _FakeStompClient transport}) live() {
      final h = _faked();

      h.client.connect();
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;

      return (client: h.client, transport: h.transport);
    }

    test('dropping a channel twice unsubscribes it once', () {
      final h = live();
      final channel = h.client.getChannelFor('/topic/user/u1/matchmaking');

      h.client.dropChannel(channel);
      h.client.dropChannel(channel);

      expect(h.transport.unsubscriptions, ['sub-0', 'sub-1']);

      h.client.dispose();
    });

    test('a channel its owner closed is unsubscribed once', () async {
      final h = live();
      final channel = h.client.getChannelFor('/topic/user/u1/matchmaking');

      await channel.sink.close();
      await channel.sink.close();
      await Future<void>.delayed(Duration.zero);

      expect(h.transport.unsubscriptions, ['sub-0', 'sub-1']);

      h.client.dispose();
    });

    test('disposing the client takes back no dropped channel again', () {
      final h = live();
      final dropped = h.client.getChannelFor('/topic/user/u1/matchmaking');

      h.client.getChannelFor('/topic/lobby');
      h.client.dropChannel(dropped);
      h.client.dispose();

      expect(h.transport.unsubscriptions, ['sub-0', 'sub-1', 'sub-2', 'sub-3']);
    });

    test('a dropped channel asked for a snapshot sends nothing', () {
      final h = live();
      final channel = h.client.getChannelFor('/topic/game/g1');

      h.client.dropChannel(channel);
      channel.resubscribe();

      expect(h.transport.unsubscriptions, ['sub-0', 'sub-1']);
      expect(h.transport.subscriptions, [
        '/topic/game/g1',
        '/topic/game/g1/errors',
      ]);

      h.client.dispose();
    });

    test('a snapshot retakes the subscription it replaces once', () {
      final h = live();
      final channel = h.client.getChannelFor('/topic/game/g1');

      channel.resubscribe();
      h.client.dropChannel(channel);

      expect(h.transport.unsubscriptions, ['sub-0', 'sub-1', 'sub-2', 'sub-3']);

      h.client.dispose();
    });

    test('a lost connection\'s subscription is not taken back on the next', () {
      final h = live();
      final channel = h.client.getChannelFor('/topic/user/u1/matchmaking');

      h.client.debugDropSocket();
      h.transport.isConnected = false;
      h.client.debugSimulateConnect();
      h.transport.isConnected = true;
      h.client.dropChannel(channel);

      expect(h.transport.unsubscriptions, ['sub-2', 'sub-3']);

      h.client.dispose();
    });

    /// A provider disposed and built again in one frame closes the old
    /// channel's sink and asks for the destination before the close is
    /// handled a microtask later: the new owner must not be handed the
    /// channel that close then takes back (EG-805).
    test('a destination asked for again while its channel is closing is '
        'heard by the new owner', () async {
      final h = live();
      final closing = h.client.getChannelFor('/topic/user/u1/matchmaking');

      unawaited(closing.sink.close());

      final fresh = h.client.getChannelFor('/topic/user/u1/matchmaking');
      final heard = <dynamic>[];
      final subscription = fresh.stream.listen(heard.add);

      await Future<void>.delayed(Duration.zero);

      h.transport.publish('/topic/user/u1/matchmaking', '{"n":1}');
      await Future<void>.delayed(Duration.zero);

      expect(heard, [
        {'n': 1},
      ]);
      expect(
        h.transport.unsubscriptions,
        ['sub-0', 'sub-1'],
        reason: 'the closed channel is taken back once, the new one kept',
      );

      await subscription.cancel();
      h.client.dispose();
    });

    /// On a slow network the replaced handler's receipt lands after the new
    /// handshake and is ignored, so nothing else forgets what it subscribed.
    test('after reconnectNow the new connection subscribes again and is the '
        'one a drop takes back', () {
      final h = live();
      final channel = h.client.getChannelFor('/topic/user/u1/matchmaking');

      h.client.reconnectNow();
      h.client.debugSimulateConnect();
      h.client.debugReceiveDisconnect();
      h.client.dropChannel(channel);

      expect(h.transport.subscriptions, hasLength(4));
      expect(h.transport.unsubscriptions, ['sub-2', 'sub-3']);

      h.client.dispose();
    });
  });
}
