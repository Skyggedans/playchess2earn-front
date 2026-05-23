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
    this.client,
    this.destination, {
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

  final ChanneledStompClient client;
  final String destination;

  final _rxController = StreamController<dynamic>();
  final _txController = StreamController<SinkMessage>();

  @override
  StreamSink<SinkMessage> get sink => _txController.sink;

  @override
  Stream<dynamic> get stream => _rxController.stream;

  @override
  String toString() => 'StompClientChannel(destination: $destination)';

  bool get isConnected => client.isConnected;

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

      if (body case {'code': String code, 'message': String message}) {
        final stompErrorCode = StompErrorCode.fromCode(code);

        _rxController.sink.addError(StompException(stompErrorCode, message));
      }
    }
  }

  // void onRxError(StompException stompError) {
  //   _rxController.sink.addError(stompError);
  // }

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
    this.subscribeToErrors = true,
    void Function(dynamic error)? onWebSocketError,
  }) {
    _plainClient = StompClient(
      config: StompConfig.sockJS(
        url: url,
        connectionTimeout: const Duration(seconds: 30),
        heartbeatIncoming: const Duration(seconds: 15),
        heartbeatOutgoing: const Duration(seconds: 15),
        stompConnectHeaders: headers,
        onConnect: _onConnect,
        onDisconnect: _onDisconnect,
        onStompError: _onStompError,
        onWebSocketError: onWebSocketError ?? (_) {},
      ),
    );

    if (startConnected) {
      _plainClient.activate();
    }
  }

  final bool subscribeToErrors;

  static final _log = Logger('ChanneledStompClient');

  final Map<String, StompClientChannel> _channels = {};
  late final StompClient _plainClient;
  final Map<StompClientChannel, StompUnsubscribe> _subscribedChannels = {};
  final Set<StompClientChannel> _sendOnlyChannels = {};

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
    _sendOnlyChannels.clear();
    _channels.clear();
    _plainClient.deactivate();
  }

  void dropChannel(StompClientChannel channel) {
    _log.info('Dropping channel $channel');
    _unsubscribeChannel(channel);
    _sendOnlyChannels.remove(channel);
    _channels.remove(channel.destination);
  }

  StompClientChannel getChannelFor(
    String destination, {
    bool subscribe = true,
  }) {
    final channel = _channels.putIfAbsent(
      destination,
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

    for (final channel in _channels.values) {
      if (!_sendOnlyChannels.contains(channel) &&
          !_subscribedChannels.containsKey(channel)) {
        _subscribeChannel(channel);
      }
    }
  }

  void _onDisconnect(StompFrame frame) {
    _log.info('STOMP disconnected: $frame');
    _subscribedChannels.clear();
  }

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
      destination: channel.destination,
      callback: channel.onRxData,
    );

    final unsubscribeErrors = subscribeToErrors
        ? _plainClient.subscribe(
            destination: '${channel.destination}/errors',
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
