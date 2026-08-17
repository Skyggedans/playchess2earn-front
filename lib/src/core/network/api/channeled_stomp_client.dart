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
  ChanneledStompClient(
    String url, {
    Map<String, String> headers = const {},
    bool startConnected = true,
    this._subscribeToErrors = true,
    void Function(dynamic error)? onWebSocketError,
  }) {
    _plainClient = StompClient(
      config: StompConfig.sockJS(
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
        onWebSocketDone: _onSocketClosed,
        onStompError: _onStompError,
        onWebSocketError: (error) {
          _onSocketClosed();
          onWebSocketError?.call(error);
        },
      ),
    );

    if (startConnected) {
      _plainClient.activate();
    }
  }

  final bool _subscribeToErrors;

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
  void reconnectNow() {
    _plainClient.deactivate();
    _plainClient.activate();
  }

  void disconnect() {
    _plainClient.deactivate();
  }

  void dispose() {
    _subscribedChannels.values.forEach((unsubscribe) => unsubscribe.call());

    _subscribedChannels.clear();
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
  StompClientChannel getChannelFor(
    String destination, {
    bool subscribe = true,
    String key = '',
  }) {
    final channel = _channels.putIfAbsent(
      '$destination#$key',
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

    _onSocketClosed();
  }

  /// The connection is gone, however it went: a clean DISCONNECT, a closed
  /// socket or a socket error. Forgetting the subscriptions is what makes the
  /// reconnect whole — [_onConnect] only re-subscribes channels it does not
  /// already believe are subscribed.
  ///
  /// A single drop can arrive twice (a socket error is followed by the socket
  /// closing), so it is reported once per connection actually lost.
  void _onSocketClosed() {
    if (_hasReportedDrop) return;

    _hasReportedDrop = true;

    _subscribedChannels.clear();

    _emitConnectionState(false);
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

  void _onStompError(StompFrame frame) {
    _log.info('STOMP error: $frame');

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

  void _unsubscribeChannel(StompClientChannel channel) {
    _subscribedChannels[channel]?.call();
  }
}
