import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/sse/server_sent_events.dart';

/// Every way of cutting [body] into two pieces gives the same events.
List<ServerSentEvent> _cutAt(String body, int at) {
  final parser = ServerSentEventParser();

  return [
    ...parser.add(body.substring(0, at)),
    ...parser.add(body.substring(at)),
    ...parser.close(),
  ];
}

const _body =
    'event: delta\ndata: {"text":"Kxd7 "}\n\n'
    'event: delta\ndata: {"text":"was the blunder."}\n\n'
    'event: done\ndata: {"remainingFreeQuestions":1}\n\n';

const _events = [
  ServerSentEvent(event: 'delta', data: '{"text":"Kxd7 "}'),
  ServerSentEvent(event: 'delta', data: '{"text":"was the blunder."}'),
  ServerSentEvent(event: 'done', data: '{"remainingFreeQuestions":1}'),
];

/// The coach's answer arrives as a `text/event-stream` body, read a chunk at a
/// time on every platform (EG-795).
void main() {
  test('a whole body reads as its events, in order', () {
    final parser = ServerSentEventParser();

    expect([...parser.add(_body), ...parser.close()], _events);
  });

  test('a body cut anywhere reads the same — mid-line, mid-field, between '
      'the two newlines that end an event', () {
    for (final at in Iterable<int>.generate(_body.length - 1, (i) => i + 1)) {
      expect(_cutAt(_body, at), _events, reason: 'cut at $at');
    }
  });

  test('a body fed one character at a time reads the same', () {
    final parser = ServerSentEventParser();

    final events = [..._body.split('').expand(parser.add), ...parser.close()];

    expect(events, _events);
  });

  test('an event is handed over only once its blank line arrives', () {
    final parser = ServerSentEventParser();

    expect(parser.add('event: delta\ndata: {"text":"a"}\n'), isEmpty);
    expect(parser.add('\n'), const [
      ServerSentEvent(event: 'delta', data: '{"text":"a"}'),
    ]);
  });

  test(r'\r\n and \r end lines as \n does, even split between chunks', () {
    final parser = ServerSentEventParser();

    final events = [
      ...parser.add('event: done\r'),
      ...parser.add('\ndata: {}\r\n\r'),
      ...parser.add('\nevent: delta\rdata: x\r\r'),
      ...parser.close(),
    ];

    expect(events, const [
      ServerSentEvent(event: 'done', data: '{}'),
      ServerSentEvent(event: 'delta', data: 'x'),
    ]);
  });

  test('several data lines join with a newline; comments and unknown fields '
      'are read past', () {
    final parser = ServerSentEventParser();

    final events = parser.add(
      ': keep-alive\nid: 7\nretry: 1000\nevent: delta\ndata: one\n'
      'data:two\n\n',
    );

    expect(events, const [ServerSentEvent(event: 'delta', data: 'one\ntwo')]);
  });

  test('an event with no event field is a message; one with no data is '
      'not dispatched', () {
    final parser = ServerSentEventParser();

    expect(parser.add('data: hi\n\nevent: ping\n\n: c\n\n'), const [
      ServerSentEvent(data: 'hi'),
    ]);
  });

  test('a body that ends without its last blank line still hands over the '
      'last event', () {
    final parser = ServerSentEventParser();

    expect(parser.add('event: done\ndata: {}'), isEmpty);
    expect(parser.close(), const [ServerSentEvent(event: 'done', data: '{}')]);
  });

  test('the decoder reads a stream of chunks the same way', () async {
    final chunks = Stream.fromIterable([
      'event: delta\nda',
      'ta: {"text":"Kxd7 "}\n',
      '\nevent: delta\ndata: {"text":"was the blunder."}\n\nevent: do',
      'ne\ndata: {"remainingFreeQuestions":1}\n\n',
    ]);

    expect(
      await chunks.transform(const ServerSentEventDecoder()).toList(),
      _events,
    );
  });
}
