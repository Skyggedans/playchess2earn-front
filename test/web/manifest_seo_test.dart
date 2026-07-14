import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('web/manifest.json', () {
    late final Map<String, dynamic> manifest;

    setUpAll(() {
      final raw = File('web/manifest.json').readAsStringSync();

      manifest = jsonDecode(raw) as Map<String, dynamic>;
    });

    test('uses the real brand name', () {
      expect(manifest['name'], 'PlayChess2Earn');
      expect(manifest['short_name'], 'PlayChess2Earn');
    });

    test('drops the Flutter template description and colors', () {
      expect(manifest['description'], isNot('A new Flutter project.'));
      expect(manifest['description'], isNotEmpty);
      expect(manifest['theme_color'], isNot('#0175C2'));
    });
  });
}
