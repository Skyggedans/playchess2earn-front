import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';

/// Groups occurrences of one defect under one eight-hex-char key.
///
/// Built from the [kind] and the normalised first line of the [message]:
/// lower-cased, whitespace collapsed, and every run that looks like an id —
/// a number, a hex string, a word with digits in it — replaced by `#`, so a
/// game id or a count in the message does not split one defect into a row
/// per occurrence. [source] joins in only for `network` and `realtime`, where
/// it names the endpoint or the channel: a 500 on `/lobby` and a 500 on
/// `/players` are two incidents. For the other kinds it is deliberately left
/// out — one provider failing cascades into every dependent, each with its
/// own name, and they are one defect.
///
/// FNV-1a rather than `String.hashCode`, which is not stable across runs or
/// platforms; the server counts on the key matching between builds.
String clientErrorFingerprint({
  required ClientErrorKind kind,
  required String message,
  String? source,
}) {
  final line = _normalise(message);

  final input = switch (kind) {
    .network || .realtime => '${kind.name}|$line|${source ?? ''}',
    .uncaught || .flutter || .provider || .log => '${kind.name}|$line',
  };

  return fnv1a32(input).toRadixString(16).padLeft(8, '0');
}

/// A word with a digit in it, a `0x` literal, or eight-plus hex letters.
final _opaqueRun = RegExp(r'0x[0-9a-f]+|[a-z0-9_]*\d[a-z0-9_]*|\b[a-f]{8,}\b');
final _whitespace = RegExp(r'\s+');

String _normalise(String message) {
  final firstLine = message.split('\n').first.trim().toLowerCase();

  return firstLine.replaceAll(_opaqueRun, '#').replaceAll(_whitespace, ' ');
}

/// 32-bit FNV-1a over the UTF-16 code units of [input].
///
/// The multiply is split so every intermediate stays below 2^53: on the web
/// an `int` is a double, and `hash * prime` would lose bits.
int fnv1a32(String input) {
  return input.codeUnits.fold(0x811c9dc5, (hash, unit) {
    final mixed = hash ^ unit;

    // prime 0x01000193 = 2^24 + 403
    return (mixed * 403 + (mixed & 0xff) * 0x1000000) & 0xffffffff;
  });
}
