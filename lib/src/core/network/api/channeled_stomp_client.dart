import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'package:stream_channel/stream_channel.dart';

extension StompFrameToString on StompFrame {
  String toStr() => 'StompFrame(command: $command, body: $body)';
}

/// What the server's STOMP ERROR message starts with when the socket's token
/// names an auth session that has been revoked (EG-537).
const String sessionRevokedErrorCode = 'SESSION_REVOKED';

/// What the broker's STOMP ERROR message starts with when it closed the
/// connection because nothing reached it within its TTL (Artemis, EG-512).
/// Under the relay only heart-beats keep a client's broker connection alive —
/// moves and commands go to the server, never to the broker — and a hidden
/// tab fires its heart-beat timer once a minute.
const String brokerTtlErrorCode = 'AMQ229014';

typedef SinkMessage = (
  String destination, {
  Map<String, String>? headers,
  String? body,
  Uint8List? binaryBody,
});

class StompClientChannel with StreamChannelMixin<dynamic> {
  StompClientChannel(
    this._client,
    this._destination, {
    Map<String, String> headers = const {},
  }) {
    _txController.stream
        .handleError((dynamic error) {
          if (error is StompException) {
            throw error;
          }
        })
        .listen(_onTxData, onDone: _onTxDone);
  }

  final ChanneledStompClient _client;
  final String _destination;

  final _rxController = StreamController<dynamic>();
  final _txController = StreamController<SinkMessage>();

  // Multiple consumers may watch the same destination (e.g. the game page and
  // a live-game card both following /topic/game/{id}). The controller itself is
  // single-subscription, so expose it as a broadcast stream; events arriving
  // before the first listener stay buffered in the controller.
  late final Stream<dynamic> _rxStream = _rxController.stream
      .asBroadcastStream();

  @override
  StreamSink<SinkMessage> get sink => _txController.sink;

  @override
  Stream<dynamic> get stream => _rxStream;

  @override
  String toString() => 'StompClientChannel(destination: $_destination)';

  /// The STOMP destination this channel is bound to. Exposed so a caller can be
  /// tested on *which* topic it subscribed to without opening a socket — the
  /// class of bug a silently-wrong destination string is.
  String get destination => _destination;

  bool get isConnected => _client.isConnected;

  /// Whether the owner has closed the sink: the channel is on its way out,
  /// and the drop that closing schedules lands a microtask later.
  bool get isClosing => _txController.isClosed;

  /// Asks the server for the current state of the destination again: the
  /// backend re-publishes it per SUBSCRIBE frame, so dropping and retaking the
  /// subscription is the cheapest way to a fresh snapshot — no reconnect, and
  /// nothing else on the socket notices.
  void resubscribe() => _client.resubscribe(this);

  void onRxData(StompFrame frame) {
    if (frame.command == 'MESSAGE' &&
        frame.body != null &&
        frame.body!.isNotEmpty) {
      final body = jsonDecode(frame.body!);

      _rxController.sink.add(body);
    }
  }

  void onRxError(StompFrame frame) {
    if (frame.body != null && frame.body!.isNotEmpty) {
      final body = jsonDecode(frame.body!);

      if (body case {
        'code': final String code,
        'message': final String message,
      }) {
        final stompErrorCode = StompErrorCode.fromCode(code);

        _rxController.sink.addError(StompException(stompErrorCode, message));
      }
    }
  }

  // void onRxError(StompException stompError) {
  //   _rxController.sink.addError(stompError);
  // }

  void _onTxData(SinkMessage message) {
    _client.send(
      destination: message.$1,
      headers: message.headers,
      body: message.body,
      binaryBody: message.binaryBody,
    );
  }

  void _onTxDone() {
    _client.dropChannel(this);
  }
}

class ChanneledStompClient {
  /// [onUnexpectedDrop] fires once per established connection that went away
  /// without [disconnect], [reconnectNow] or [dispose] asking for it, with the
  /// STOMP ERROR frame's message when one preceded the close, or the socket
  /// error when there was one. A CONNECT the server refused never fires it:
  /// there was no connection to lose.
  ///
  /// [onSessionRevoked] fires for every ERROR frame that says the token's auth
  /// session is revoked ([sessionRevokedErrorCode]), whether it closed a
  /// connection or refused one being opened: reconnecting with the same token
  /// would only be refused again, every [reconnectDelay], for as long as the
  /// token lasts (EG-537).
  ///
  /// A connection the broker closed for its silence ([brokerTtlErrorCode]) is
  /// a drop like any other, but it is taken straight back, without waiting out
  /// [reconnectDelay]: nothing was wrong with it, and the server's grace
  /// window runs from the drop (EG-512).
  ///
  /// [debugCreateClient] is a test-only seam: it builds the package's client
  /// over [config], so a test can stand in one whose transport it controls.
  ChanneledStompClient(
    String url, {
    Map<String, String> headers = const {},
    bool startConnected = true,
    this._subscribeToErrors = true,
    this._onWebSocketError,
    this._onUnexpectedDrop,
    this._onSessionRevoked,
    StompClient Function(StompConfig config)? debugCreateClient,
  }) {
    final config = StompConfig.sockJS(
      url: url,
      connectionTimeout: const Duration(seconds: 30),
      heartbeatIncoming: const Duration(seconds: 15),
      heartbeatOutgoing: const Duration(seconds: 15),
      reconnectDelay: reconnectDelay,
      stompConnectHeaders: headers,
      onConnect: _onConnect,
      onDisconnect: _onDisconnect,
      // A dropped network never sends a DISCONNECT frame — the socket just
      // closes, which surfaces here and nowhere else. Without this the client
      // silently believes it is still connected and, worse, keeps its channels
      // marked as subscribed, so the reconnect never re-subscribes them.
      onWebSocketDone: _onSocketDone,
      onStompError: _onStompError,
      onWebSocketError: _onSocketError,
    );

    _plainClient =
        debugCreateClient?.call(config) ?? StompClient(config: config);

    if (startConnected) {
      _plainClient.activate();
    }
  }

  final bool _subscribeToErrors;
  final void Function(dynamic error)? _onWebSocketError;
  final void Function(String reason, Object? error)? _onUnexpectedDrop;
  final void Function()? _onSessionRevoked;

  /// How long the client waits between reconnect attempts after the socket
  /// drops. Fixed (the package has no backoff) and exposed so a UI counting
  /// down to the next attempt shows the real interval rather than a guess.
  static const reconnectDelay = Duration(seconds: 5);

  static final _log = Logger('ChanneledStompClient');

  final Map<String, StompClientChannel> _channels = {};
  late final StompClient _plainClient;
  final Map<StompClientChannel, StompUnsubscribe> _subscribedChannels = {};
  final Set<StompClientChannel> _sendOnlyChannels = {};
  final _connectionController = StreamController<bool>.broadcast();

  // Starts true: there is no connection to lose until the first one is made.
  bool _hasReportedDrop = true;

  // Whether the close now under way is one this client asked for. The package
  // reports a deactivate() the same way it reports a dead network — a receipt
  // or a closed socket, later and asynchronously — so the intent is recorded
  // here, before the close, and consulted when it lands.
  bool _isClosingIntentionally = false;

  // The ERROR frame's message, kept for the close the server sends right
  // after it: the frame and the close are one incident, and the frame is the
  // half that says why.
  String? _pendingDropReason;

  bool get isConnected => _plainClient.connected;

  /// Connection state changes: true on every (re)connect, false on disconnect.
  /// Broadcast and change-only — late consumers should seed with [isConnected].
  Stream<bool> get connectionChanges => _connectionController.stream;

  void connect() {
    _plainClient.activate();
  }

  /// Retries the connection right now instead of waiting out [reconnectDelay].
  /// Goes through deactivate() first: activate() alone leaves the pending
  /// reconnect timer armed, which would then open a second connection.
  ///
  /// The subscriptions go with the connection that made them, here and not
  /// at its close: on a slow network the close lands after the new handshake
  /// and is ignored, and the new connection would otherwise take every
  /// channel for subscribed already and leave it deaf (EG-797).
  void reconnectNow() {
    _isClosingIntentionally = true;
    _subscribedChannels.clear();
    _plainClient.deactivate();
    _plainClient.activate();
  }

  void disconnect() {
    _isClosingIntentionally = true;
    _plainClient.deactivate();
  }

  void dispose() {
    _isClosingIntentionally = true;
    _subscribedChannels.keys.toList().forEach(_unsubscribeChannel);
    _sendOnlyChannels.clear();
    _channels.clear();
    _plainClient.deactivate();
    _connectionController.close();
  }

  void dropChannel(StompClientChannel channel) {
    _log.info('Dropping channel $channel');
    _unsubscribeChannel(channel);
    _sendOnlyChannels.remove(channel);
    _channels.removeWhere((_, cached) => identical(cached, channel));
  }

  /// [key] separates consumers of the same [destination] into independent
  /// channels, each with its own STOMP subscription. The backend re-publishes
  /// the current state per SUBSCRIBE frame, so a consumer that needs that
  /// snapshot (e.g. the game page) must not share a subscription with one that
  /// already consumed it (e.g. a live-game card).
  ///
  /// A cached channel whose owner has closed it is never handed out again: a
  /// provider disposed and built again in one frame asks for the destination
  /// before the close is handled, and the drop that follows would take the
  /// subscription out from under the new owner (EG-805). The new owner gets a
  /// channel of its own, and the drop takes back only the closed one.
  StompClientChannel getChannelFor(
    String destination, {
    bool subscribe = true,
    String key = '',
  }) {
    final cacheKey = '$destination#$key';

    if (_channels[cacheKey]?.isClosing ?? false) _channels.remove(cacheKey);

    final channel = _channels.putIfAbsent(
      cacheKey,
      () => StompClientChannel(this, destination),
    );

    if (subscribe) {
      _sendOnlyChannels.remove(channel);
    } else {
      _sendOnlyChannels.add(channel);
    }

    if (subscribe &&
        _plainClient.connected &&
        !_subscribedChannels.containsKey(channel)) {
      _subscribeChannel(channel);
    }

    _log.info('Got channel $channel');

    return channel;
  }

  void send({
    required String destination,
    Map<String, String>? headers,
    String? body,
    Uint8List? binaryBody,
  }) {
    _plainClient.send(
      destination: destination,
      headers: headers,
      body: body,
      binaryBody: binaryBody,
    );
  }

  void _onConnect(StompFrame frame) {
    _log.info('STOMP connected: $frame');

    _hasReportedDrop = false;
    _isClosingIntentionally = false;
    _pendingDropReason = null;

    _channels.values
        .where(
          (channel) =>
              !_sendOnlyChannels.contains(channel) &&
              !_subscribedChannels.containsKey(channel),
        )
        .forEach(_subscribeChannel);

    _emitConnectionState(true);
  }

  void _onDisconnect(StompFrame frame) {
    _log.info('STOMP disconnected: $frame');

    // The package hands every handler the same callbacks, and a DISCONNECT
    // receipt can arrive for a handler reconnectNow() already replaced —
    // after the new handshake, on a slow network. The live handler is marked
    // not-connected before its receipt is delivered, so a receipt that finds
    // a connection up belongs to a dead handler: ignoring it keeps the new
    // connection's subscriptions and reports no drop that did not happen.
    if (_plainClient.connected) return;

    _onSocketClosed();
  }

  void _onSocketError(dynamic error) {
    _onSocketClosed(reason: 'socket error', error: error);
    _onWebSocketError?.call(error);
  }

  /// The socket closed under the client. Looked at one microtask later, not
  /// now: the package marks a handler not-connected only after this callback
  /// returns, so a live handler's close reads as connected here and as gone
  /// by then — while the close of a handler reconnectNow() already replaced
  /// (its socket goes last, after the receipt [_onDisconnect] ignores) still
  /// finds the new connection up, and is nothing to act on.
  void _onSocketDone() {
    scheduleMicrotask(() {
      if (_plainClient.connected) return;

      _onSocketClosed();
    });
  }

  /// The connection is gone, however it went: a clean DISCONNECT, a closed
  /// socket or a socket error. Forgetting the subscriptions is what makes the
  /// reconnect whole — [_onConnect] only re-subscribes channels it does not
  /// already believe are subscribed.
  ///
  /// A single drop can arrive twice (a socket error is followed by the socket
  /// closing), so it is reported once per connection actually lost — and
  /// handed to [_onUnexpectedDrop] only when nobody here asked for the close.
  ///
  /// A connection the broker closed for its silence is retried at once, and
  /// only by a client the package keeps connected: the package retries
  /// nothing else, so there is nothing else to bring forward.
  void _onSocketClosed({String reason = 'closed', Object? error}) {
    if (_hasReportedDrop) return;

    _hasReportedDrop = true;

    _subscribedChannels.clear();

    _emitConnectionState(false);

    if (_isClosingIntentionally) return;

    final dropReason = _pendingDropReason ?? reason;

    _onUnexpectedDrop?.call(dropReason, error);

    if (dropReason.startsWith(brokerTtlErrorCode) && _plainClient.isActive) {
      reconnectNow();
    }
  }

  // dispose() calls deactivate() then closes the controller, but the STOMP
  // (dis)connect it triggers fires asynchronously (on a later receipt frame) —
  // by then the controller is closed, so guard against "add after close".
  void _emitConnectionState(bool connected) {
    if (!_connectionController.isClosed) _connectionController.add(connected);
  }

  /// Test-only seam: emits a connection-state change exactly as the STOMP
  /// (dis)connect callbacks do, to exercise the post-dispose guard above without
  /// a live STOMP transport.
  void debugEmitConnectionState(bool connected) =>
      _emitConnectionState(connected);

  /// Test-only seam: the CONNECTED frame arriving, without a live transport.
  void debugSimulateConnect() => _onConnect(StompFrame(command: 'CONNECTED'));

  /// Test-only seam: the socket closing under the client, as a dropped network
  /// does — no DISCONNECT frame, just a dead transport.
  void debugDropSocket() => _onSocketClosed();

  /// Test-only seam: the package's done callback as it is delivered — before
  /// the handler marks itself gone, so the close is judged a microtask later.
  void debugSocketDone() => _onSocketDone();

  /// Test-only seam: the transport failing with [error], as a refused or
  /// reset socket does.
  void debugFailSocket(Object error) => _onSocketError(error);

  /// Test-only seam: an ERROR frame arriving from the server.
  void debugReceiveStompError(StompFrame frame) => _onStompError(frame);

  /// Test-only seam: the receipt for a DISCONNECT the client sent.
  void debugReceiveDisconnect() =>
      _onDisconnect(StompFrame(command: 'RECEIPT'));

  /// An ERROR frame is the server's last word before it closes the socket
  /// (STOMP 1.2 requires the close), so the message is only remembered here
  /// and reported once, by the close that follows. A refused CONNECT lands
  /// here too, and stays silent: with no connection up, the close is not a
  /// drop — a declared outage answering every attempt would otherwise be a
  /// report every five seconds.
  void _onStompError(StompFrame frame) {
    _log.info('STOMP error: $frame');

    final reason = frame.headers['message'] ?? frame.body;

    _pendingDropReason = reason;

    if (reason != null && reason.startsWith(sessionRevokedErrorCode)) {
      _onSessionRevoked?.call();
    }

    // if (frame.headers as Map
    //     case {
    //       'message': String code,
    //       'destination': String destination,
    //     }) {
    //   if (_channels.containsKey(destination)) {
    //     final channel = _channels[destination]!;
    //     final stompErrorCode = StompErrorCode.fromCode(code);

    //     channel.onRxError(StompException(stompErrorCode, frame.body));
    //     dropChannel(channel);
    //   }
    // }
  }

  void _subscribeChannel(StompClientChannel channel) {
    final unsubscribeData = _plainClient.subscribe(
      destination: channel._destination,
      callback: channel.onRxData,
    );

    final unsubscribeErrors = _subscribeToErrors
        ? _plainClient.subscribe(
            destination: '${channel._destination}/errors',
            callback: channel.onRxError,
          )
        : null;

    _subscribedChannels.putIfAbsent(
      channel,
      () => ({Map<String, String>? unsubscribeHeaders}) {
        unsubscribeData(unsubscribeHeaders: unsubscribeHeaders);
        unsubscribeErrors?.call(unsubscribeHeaders: unsubscribeHeaders);
      },
    );
  }

  /// Takes [channel]'s subscription back, once: the entry goes with the
  /// UNSUBSCRIBE, so a second drop, a dispose or a snapshot asked of a dropped
  /// channel finds nothing to send. The server answers an UNSUBSCRIBE for an
  /// id it no longer holds with an ERROR frame, and the ERROR closes the whole
  /// socket, every other feed on it included (EG-797).
  void _unsubscribeChannel(StompClientChannel channel) {
    _subscribedChannels.remove(channel)?.call();
  }

  /// Retakes [channel]'s subscription so the server publishes its snapshot
  /// again. Nothing happens while disconnected: the reconnect resubscribes
  /// every channel anyway, snapshot included.
  void resubscribe(StompClientChannel channel) {
    if (!_subscribedChannels.containsKey(channel)) return;

    _unsubscribeChannel(channel);

    if (_plainClient.connected) {
      _subscribeChannel(channel);
    }
  }
}
