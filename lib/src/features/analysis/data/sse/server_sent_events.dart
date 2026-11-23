import 'dart:async';

import 'package:flutter/foundation.dart';

/// One dispatched event of a `text/event-stream` body.
@immutable
class ServerSentEvent {
  const ServerSentEvent({this.event = 'message', required this.data});

  /// The `event:` field — `message` when the server named none.
  final String event;

  /// The `data:` lines, joined by `\n`.
  final String data;

  @override
  bool operator ==(Object other) =>
      other is ServerSentEvent && other.event == event && other.data == data;

  @override
  int get hashCode => Object.hash(event, data);

  @override
  String toString() => 'ServerSentEvent($event, $data)';
}

/// The event-stream format, read a chunk at a time.
///
/// Pure and synchronous: hand it text as it arrives with [add], in pieces cut
/// anywhere — mid-line, mid-field, between the two newlines that end an
/// event — and it hands back the events each piece completed. [close] ends the
/// body and dispatches an event the server left without its closing blank
/// line. Lines end in `\n`, `\r\n` or `\r`; `:` lines are comments; the one
/// space after a field's colon is not part of its value. `id:` and `retry:`
/// are read past: nothing here reconnects.
class ServerSentEventParser {
  final StringBuffer _line = StringBuffer();
  final List<String> _data = [];
  String? _event;

  /// A `\r` ended the last chunk, so a `\n` opening the next one belongs to it.
  bool _wasCarriageReturn = false;

  List<ServerSentEvent> add(String chunk) {
    final events = <ServerSentEvent>[];

    for (final char in chunk.split('')) {
      final wasCarriageReturn = _wasCarriageReturn;

      _wasCarriageReturn = false;

      if (char == '\n' && wasCarriageReturn) continue;

      if (char == '\r' || char == '\n') {
        _wasCarriageReturn = char == '\r';

        final event = _endLine();

        if (event != null) events.add(event);

        continue;
      }

      _line.write(char);
    }

    return events;
  }

  /// The body ended: whatever was still being read is dispatched if it holds
  /// data, as a server that closes after its last line means it.
  List<ServerSentEvent> close() {
    if (_line.isNotEmpty) _field(_line.toString());

    _line.clear();

    final event = _dispatch();

    return [?event];
  }

  ServerSentEvent? _endLine() {
    final line = _line.toString();

    _line.clear();

    if (line.isEmpty) return _dispatch();

    _field(line);

    return null;
  }

  void _field(String line) {
    if (line.startsWith(':')) return;

    final colon = line.indexOf(':');
    final name = colon < 0 ? line : line.substring(0, colon);
    final raw = colon < 0 ? '' : line.substring(colon + 1);
    final value = raw.startsWith(' ') ? raw.substring(1) : raw;

    switch (name) {
      case 'event':
        _event = value;
      case 'data':
        _data.add(value);
    }
  }

  ServerSentEvent? _dispatch() {
    final event = _event;
    final data = List.of(_data);

    _event = null;
    _data.clear();

    if (data.isEmpty) return null;

    return ServerSentEvent(
      event: event == null || event.isEmpty ? 'message' : event,
      data: data.join('\n'),
    );
  }
}

/// [ServerSentEventParser] over a stream of decoded text.
class ServerSentEventDecoder
    extends StreamTransformerBase<String, ServerSentEvent> {
  const ServerSentEventDecoder();

  @override
  Stream<ServerSentEvent> bind(Stream<String> stream) async* {
    final parser = ServerSentEventParser();

    await for (final chunk in stream) {
      yield* Stream.fromIterable(parser.add(chunk));
    }

    yield* Stream.fromIterable(parser.close());
  }
}
