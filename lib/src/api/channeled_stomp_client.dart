import 'dart:async';
import 'dart:typed_data';

import 'package:logging/logging.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';
import 'package:stomp_dart_client/stomp_handler.dart';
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
    this.client,
    this.destination, {
    Map<String, String> headers = const {},
  }) {
    _txController.stream.listen(_onTxData, onDone: _onTxDone);
  }

  final ChanneledStompClient client;
  final String destination;

  final _rxController = StreamController<StompFrame>();
  final _txController = StreamController<SinkMessage>();

  @override
  StreamSink<SinkMessage> get sink => _txController.sink;

  @override
  Stream<StompFrame> get stream => _rxController.stream;

  @override
  String toString() => 'StompClientChannel { destination: $destination }';

  bool get isConnected => client.isConnected;

  void onRxData(StompFrame frame) {
    if (frame.command == 'MESSAGE') {
      _rxController.sink.add(frame);
    }
  }

  void _onTxData(SinkMessage message) {
    client.send(
      destination: message.$1,
      headers: message.headers,
      body: message.body,
      binaryBody: message.binaryBody,
    );
  }

  void _onTxDone() {
    client.dropChannel(this);
  }
}

class ChanneledStompClient {
  ChanneledStompClient(
    String url, {
    Map<String, String> headers = const {},
    bool startConnected = true,
  }) {
    _plainClient = StompClient(
      config: StompConfig.sockJS(
        url: url,
        connectionTimeout: const Duration(seconds: 30),
        heartbeatIncoming: const Duration(seconds: 1),
        heartbeatOutgoing: const Duration(seconds: 1),
        stompConnectHeaders: headers,
        onConnect: _onConnect,
        onDisconnect: _onDisconnect,
        onStompError: _onStompError,
        onWebSocketError: _onWebSocketError,
      ),
    );

    if (startConnected) {
      _plainClient.activate();
    }
  }

  static final _log = Logger('ChanneledStompClient');

  final List<StompClientChannel> _channels = [];
  late final StompClient _plainClient;
  final Map<StompClientChannel, StompUnsubscribe> _subscribedChannels = {};

  bool get isConnected => _plainClient.connected;

  void connect() {
    _plainClient.activate();
  }

  void disconnect() {
    _plainClient.deactivate();
  }

  void dispose() {
    for (final unsubscribe in _subscribedChannels.values) {
      unsubscribe.call();
    }

    _subscribedChannels.clear();
    _channels.clear();
    _plainClient.deactivate();
  }

  StompClientChannel getChannelFor(String destination) {
    final channel = StompClientChannel(this, destination);

    _channels.add(channel);

    if (_plainClient.connected) {
      _subscribeChannel(channel);
    }

    _log.info('Created channel $channel');

    return channel;
  }

  void dropChannel(StompClientChannel channel) {
    _log.info('Dropping channel $channel');
    _unsubscribeChannel(channel);
    _channels.remove(channel);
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

  void _subscribeChannel(StompClientChannel channel) {
    final unsubscribe = _plainClient.subscribe(
      destination: channel.destination,
      callback: channel.onRxData,
    );

    _subscribedChannels.putIfAbsent(channel, () => unsubscribe);
  }

  void _unsubscribeChannel(StompClientChannel channel) {
    _subscribedChannels[channel]?.call();
  }

  void _onConnect(StompFrame frame) {
    _log.info('STOMP connected: $frame');

    for (final channel in _channels) {
      _subscribeChannel(channel);
    }
  }

  void _onDisconnect(StompFrame frame) {
    _log.info('STOMP disconnected: $frame');
    _subscribedChannels.clear();
  }

  void _onStompError(StompFrame frame) {
    _log.info('STOMP error: $frame');
  }

  void _onWebSocketError(dynamic error) {
    _log.info('WebSocket error: $error');
  }
}
