import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/fingerprint.dart';

void main() {
  group('fnv1a32', () {
    /// The published FNV-1a test vectors — the hash has to match across
    /// builds and platforms, or the server's grouping breaks on every deploy.
    test('matches the reference vectors', () {
      expect(fnv1a32(''), 0x811c9dc5);
      expect(fnv1a32('a'), 0xe40c292c);
      expect(fnv1a32('foobar'), 0xbf9cf968);
    });
  });

  group('clientErrorFingerprint', () {
    test('is eight lowercase hex characters', () {
      final fingerprint = clientErrorFingerprint(
        kind: .provider,
        message: 'Bad state: boom',
      );

      expect(fingerprint, matches(RegExp(r'^[0-9a-f]{8}$')));
    });

    test('is stable for the same input', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'Bad state: boom'),
        clientErrorFingerprint(kind: .provider, message: 'Bad state: boom'),
      );
    });

    test('differs by kind', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'boom'),
        isNot(clientErrorFingerprint(kind: .uncaught, message: 'boom')),
      );
    });

    test('differs by message', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'boom'),
        isNot(clientErrorFingerprint(kind: .provider, message: 'bang')),
      );
    });

    /// A stack or a diagnostics tree after the headline differs per instance;
    /// only the headline says what went wrong.
    test('only the first line counts', () {
      expect(
        clientErrorFingerprint(kind: .flutter, message: 'boom\nat foo'),
        clientErrorFingerprint(kind: .flutter, message: 'boom\nat bar'),
      );
    });

    test('ignores case and runs of whitespace', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'Boom   x'),
        clientErrorFingerprint(kind: .provider, message: 'boom x'),
      );
    });

    /// Ids, counts and hashes change per occurrence of the same defect.
    test('normalises digits', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'Game 42 not found'),
        clientErrorFingerprint(kind: .provider, message: 'Game 7 not found'),
      );
    });

    test('normalises hex ids', () {
      expect(
        clientErrorFingerprint(
          kind: .provider,
          message: 'user deadbeef01 is missing',
        ),
        clientErrorFingerprint(
          kind: .provider,
          message: 'user cafebabe02 is missing',
        ),
      );
    });

    test('normalises opaque mixed ids', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'game 9je9uqI5 gone'),
        clientErrorFingerprint(kind: .provider, message: 'game Ab3kZ9 gone'),
      );
    });

    test('keeps ordinary words apart', () {
      expect(
        clientErrorFingerprint(kind: .provider, message: 'bad state'),
        isNot(clientErrorFingerprint(kind: .provider, message: 'bad fade')),
      );
    });

    /// A 500 on `/lobby` and a 500 on `/players` are two incidents.
    test('source participates for network', () {
      expect(
        clientErrorFingerprint(
          kind: .network,
          message: 'HTTP 500',
          source: 'GET /lobby',
        ),
        isNot(
          clientErrorFingerprint(
            kind: .network,
            message: 'HTTP 500',
            source: 'GET /players',
          ),
        ),
      );
    });

    test('source participates for realtime', () {
      expect(
        clientErrorFingerprint(
          kind: .realtime,
          message: 'closed',
          source: 'stomp',
        ),
        isNot(
          clientErrorFingerprint(
            kind: .realtime,
            message: 'closed',
            source: 'livekit:room',
          ),
        ),
      );
    });

    /// One provider failing cascades into every dependent, each with its own
    /// name — they are one defect, and must land in one row.
    test('source is ignored for the other kinds', () {
      for (final kind in const [
        ClientErrorKind.uncaught,
        ClientErrorKind.flutter,
        ClientErrorKind.provider,
        ClientErrorKind.log,
      ]) {
        expect(
          clientErrorFingerprint(kind: kind, message: 'boom', source: 'a'),
          clientErrorFingerprint(kind: kind, message: 'boom', source: 'b'),
          reason: kind.name,
        );
      }
    });
  });
}
