import 'dart:io';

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
      expect(
        robots,
        contains('Sitemap: https://playchess2earn.com/sitemap.xml'),
      );
    });

    test('disallows the private/auth routes', () {
      expect(robots, contains('Disallow: /settings'));
      expect(robots, contains('Disallow: /@me'));
      expect(robots, contains('Disallow: /signin'));
      expect(robots, contains('Disallow: /add-funds'));
    });
  });

  group('web/og-default.png', () {
    test('exists as a real PNG', () {
      final file = File('web/og-default.png');

      expect(file.existsSync(), isTrue);

      final bytes = file.readAsBytesSync();

      expect(bytes.length, greaterThan(1000));
      // PNG magic number.
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    });
  });
}
