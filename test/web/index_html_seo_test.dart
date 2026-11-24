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
      expect(html, contains('<title>PlayInChess'));
    });

    test('keeps a static theme-color', () {
      expect(html, contains('name="theme-color"'));
    });

    test('has SSI include markers for the backend SEO fragments', () {
      // Per-route title/description/OG/Twitter/JSON-LD are injected here by nginx
      // SSI from the backend `seo` module (see SeoService); the static file only
      // carries a fallback <title>.
      expect(html, contains('<!--# include virtual="/__seo_head"'));
      expect(html, contains('<!--# include virtual="/__seo_body" -->'));
    });

    test('carries one title, printed only when the SSI fragment is empty', () {
      // The fallback used to follow the include, so every served page had two
      // <title> elements (EG-832). As the include's stub, nginx prints it only
      // when the backend sends nothing; without nginx it is plain markup.
      expect('<title>'.allMatches(html).length, 1);
      expect(
        html,
        contains(
          '<!--# include virtual="/__seo_head" stub="seo_head_fallback" -->',
        ),
      );

      final block = html.indexOf('<!--# block name="seo_head_fallback" -->');
      final title = html.indexOf('<title>');
      final end = html.indexOf('<!--# endblock -->');

      expect(block, isNot(-1));
      expect(title, greaterThan(block));
      expect(end, greaterThan(title));
      expect(end, lessThan(html.indexOf('stub="seo_head_fallback"')));
    });

    test(
      'does not hard-code per-route OG tags (owned by the SSI fragment)',
      () {
        expect(html, isNot(contains('property="og:title"')));
      },
    );
  });
}
