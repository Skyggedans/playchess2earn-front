import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every page the web image serves carries the hardening headers (EG-694):
/// it may not be framed by another site but Telegram's web client, which runs
/// the Mini App in an iframe (EG-850), its responses are not sniffed into
/// another type, it sends no full URL to other origins, and the browser keeps
/// to HTTPS.
///
/// nginx drops a server-level `add_header` in any location that sets one of
/// its own, and index.html is served from such a location. So the headers sit
/// in one snippet, included by the server and again by every location that
/// adds a header.
void main() {
  late String nginx;
  late String snippet;

  setUpAll(() {
    nginx = File('nginx.conf').readAsStringSync();
    snippet = File('nginx-security-headers.conf').readAsStringSync();
  });

  test('the snippet sets every hardening header, on error responses too', () {
    for (final header in [
      'Content-Security-Policy',
      'X-Content-Type-Options',
      'Referrer-Policy',
      'Strict-Transport-Security',
    ]) {
      expect(
        RegExp('add_header\\s+$header\\s+.+\\s+always;').hasMatch(snippet),
        isTrue,
        reason: '$header is missing or not `always`',
      );
    }

    // Another site may not frame it; its own origin may, for auth.html, and
    // so may web.telegram.org, which opens the Mini App in an iframe.
    expect(
      snippet,
      contains("frame-ancestors 'self' https://web.telegram.org"),
    );
  });

  test('no X-Frame-Options overrides the framing policy', () {
    // X-Frame-Options can name no other origin than our own, so with it a
    // browser that reads it before the CSP refuses Telegram's web client.
    // frame-ancestors says everything it said, and more precisely.
    expect(RegExp(r'add_header\s+X-Frame-Options').hasMatch(snippet), isFalse);
  });

  test('the server block includes the snippet', () {
    expect(nginx, contains('include /etc/nginx/security-headers.conf;'));
  });

  test('every location that adds a header of its own includes it again', () {
    final locations = RegExp(
      r'location[^{]*\{(?:[^{}]|\{[^{}]*\})*\}',
    ).allMatches(nginx).map((match) => match.group(0)!);
    final adding = locations.where((body) => body.contains('add_header'));

    expect(adding, isNotEmpty);

    for (final body in adding) {
      expect(
        body,
        contains('include /etc/nginx/security-headers.conf;'),
        reason: body.split('\n').first,
      );
    }
  });

  test('the image ships the snippet where nginx.conf includes it from', () {
    expect(
      File('Dockerfile').readAsStringSync(),
      contains(
        'COPY nginx-security-headers.conf /etc/nginx/security-headers.conf',
      ),
    );
  });
}
