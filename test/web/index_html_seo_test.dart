import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('web/index.html SEO shell', () {
    late final String html;

    setUpAll(() {
      html = File('web/index.html').readAsStringSync();
    });

    test('drops the Flutter template placeholders', () {
      expect(html, isNot(contains('A new Flutter project.')));
      expect(html, contains('<title>PlayChess2Earn'));
    });

    test('keeps a static theme-color', () {
      expect(html, contains('name="theme-color"'));
    });

    test('has SSI include markers for the backend SEO fragments', () {
      // Per-route title/description/OG/Twitter/JSON-LD are injected here by nginx
      // SSI from the backend `seo` module (see SeoService); the static file only
      // carries a fallback <title>.
      expect(html, contains('<!--# include virtual="/__seo_head" -->'));
      expect(html, contains('<!--# include virtual="/__seo_body" -->'));
    });

    test(
      'does not hard-code per-route OG tags (owned by the SSI fragment)',
      () {
        expect(html, isNot(contains('property="og:title"')));
      },
    );
  });
}
