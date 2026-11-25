import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Which hosts the Google tag and Clarity report from (EG-852).
///
/// The real site's analytics carry the SEO and pitch numbers, so only the real
/// site may send to them. The test-money site at test.playinchess.com is a
/// subdomain like any other and must stay out, with local and dev runs.
void main() {
  late List<RegExp> gates;

  setUpAll(() {
    final index = File('web/index.html').readAsStringSync();

    gates = RegExp(
      r'if \(!/(.+?)/\.test\(location\.hostname\)\) return;',
    ).allMatches(index).map((match) => RegExp(match.group(1)!)).toList();
  });

  test('the Google tag and Clarity each have a host gate', () {
    expect(gates, hasLength(2));
  });

  for (final host in ['playinchess.com', 'www.playinchess.com']) {
    test('$host reports', () {
      expect(gates.every((gate) => gate.hasMatch(host)), isTrue);
    });
  }

  for (final host in [
    'test.playinchess.com',
    'test-api.playinchess.com',
    'localhost',
    'playinchess.com.evil.example',
  ]) {
    test('$host sends nothing', () {
      expect(gates.any((gate) => gate.hasMatch(host)), isFalse);
    });
  }
}
