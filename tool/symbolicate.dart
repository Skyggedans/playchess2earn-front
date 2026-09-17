// Maps the minified frames of a stored client-error `stackTrace` back to
// Dart. A release build's frames look like
//
//     at A.n (https://playchess2earn.com/main.dart.js?v=<sha>:1234:56)
//
// and only the source map of that exact build can read them. The web image
// keeps it out of the nginx root (it de-minifies the whole app), at
// /usr/share/pc2e/maps/<sha>.map, where <sha> is the report's `buildId`.
//
// Usage:
//   docker cp <container>:/usr/share/pc2e/maps/<sha>.map .
//   dart run tool/symbolicate.dart <sha>.map stack.txt
//   jq -r .stackTrace report.json | dart run tool/symbolicate.dart <sha>.map
//
// `<container>` is `docker compose ps -q app` in the front checkout on the
// host. The trace may be pasted straight out of the JSON (`\n` escapes are
// understood) or as text; frames of a deferred part file need that file's
// own map and are printed unchanged, as is anything that is not a frame.
import 'dart:convert';
import 'dart:io';

import 'package:source_maps/source_maps.dart';

/// One `<script>.js:LINE:COL` reference, 1-based as browsers print them, with
/// the `?v=<sha>` cache-buster already stripped.
typedef JsFrame = ({String script, int line, int column});

/// The location token of a frame: an optional URL prefix, the script name
/// (up to the query string), then `:LINE:COL`. Chrome wraps the token in
/// parentheses, Firefox and Safari put it after `@`, so neither may be part
/// of the URL.
final _frameToken = RegExp(
  r'(?<url>[^\s()@]*?(?<script>[^/\s()@]+\.js))(?:\?[^\s():]*)?:(?<line>\d+):(?<column>\d+)',
);

/// The frame on [line], or null when the line carries none.
JsFrame? parseJsFrame(String line) {
  final match = _frameToken.firstMatch(line);

  return match == null ? null : _frameOf(match);
}

JsFrame _frameOf(RegExpMatch match) => (
  script: match.namedGroup('script')!,
  line: int.parse(match.namedGroup('line')!),
  column: int.parse(match.namedGroup('column')!),
);

/// `file:line:column symbol` for [frame], or null when the map has nothing
/// at that position. The map counts from 0, browsers from 1.
String? describeFrame(JsFrame frame, Mapping mapping) {
  final span = mapping.spanFor(frame.line - 1, frame.column - 1);

  if (span == null) return null;

  final source = _sourcePath(span.sourceUrl?.toString() ?? '?');
  final symbol = span.isIdentifier ? ' ${span.text}' : '';

  return '$source:${span.start.line + 1}:${span.start.column + 1}$symbol';
}

/// [stackTrace] with every frame of the map's script rewritten in place.
String symbolicate(String stackTrace, SingleMapping mapping) {
  final script = mapping.targetUrl?.split('/').last;

  return LineSplitter.split(
    stackTrace.replaceAll(r'\n', '\n'),
  ).map((line) => _symbolicateLine(line, mapping, script)).join('\n');
}

String _symbolicateLine(String line, SingleMapping mapping, String? script) {
  final match = _frameToken.firstMatch(line);

  if (match == null) return line;

  final frame = _frameOf(match);

  if (script != null && frame.script != script) return line;

  final description = describeFrame(frame, mapping);

  if (description == null) return line;

  return line.replaceRange(match.start, match.end, description);
}

/// dart2js writes sources relative to its output directory, three (own code)
/// or five (pub cache, SDK checkout) levels down; the `../` prefix says
/// nothing to a reader.
String _sourcePath(String url) => url.replaceFirst(RegExp(r'^(\.\./)+'), '');

const _usage = 'usage: dart run tool/symbolicate.dart <build>.map [stack.txt]';

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.length > 2) {
    stderr.writeln(_usage);
    exit(64);
  }

  final mapping = parse(File(args.first).readAsStringSync());

  if (mapping is! SingleMapping) {
    stderr.writeln('${args.first}: not a single-file source map');
    exit(65);
  }

  final stackTrace = args.length == 2
      ? File(args[1]).readAsStringSync()
      : await stdin.transform(utf8.decoder).join();

  stdout.writeln(symbolicate(stackTrace, mapping));
}
