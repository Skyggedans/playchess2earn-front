import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('web/robots.txt', () {
    late final String robots;

    setUpAll(() {
      robots = File('web/robots.txt').readAsStringSync();
    });

    test('allows crawling and advertises the sitemap', () {
      expect(robots, contains('User-agent: *'));
      expect(robots, contains('Allow: /'));
      expect(robots, contains('Sitemap: https://playinchess.com/sitemap.xml'));
    });

    test('disallows the private/auth routes', () {
      expect(robots, contains('Disallow: /settings'));
      expect(robots, contains('Disallow: /@me'));
      expect(robots, contains('Disallow: /signin'));
      expect(robots, contains('Disallow: /add-funds'));
    });
  });

  // The link-preview card (EG-847). og-default.png keeps its URL for caches
  // that still hold it, but now carries the same PlayInChess card.
  for (final name in ['og-image-v2.png', 'og-default.png']) {
    group('web/$name', () {
      test('is a 1200x630 PNG, the size every link preview expects', () {
        final file = File('web/$name');

        expect(file.existsSync(), isTrue);

        final bytes = file.readAsBytesSync();

        // PNG magic number, then the IHDR width and height, big-endian.
        expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
        expect(ByteData.sublistView(bytes, 16, 24).getUint32(0), 1200);
        expect(ByteData.sublistView(bytes, 16, 24).getUint32(4), 630);
      });
    });
  }

  test('the two cards are the same picture', () {
    expect(
      File('web/og-default.png').readAsBytesSync(),
      File('web/og-image-v2.png').readAsBytesSync(),
    );
  });

  test('the install manifest does not sell play-to-earn', () {
    final manifest = File('web/manifest.json').readAsStringSync();

    expect(manifest.toLowerCase(), isNot(contains('play-to-earn')));
  });
}
