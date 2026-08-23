import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

void main() {
  group('formatCompactCount', () {
    test('counts under a thousand are written out', () {
      expect(formatCompactCount(0), '0');
      expect(formatCompactCount(23), '23');
      expect(formatCompactCount(999), '999');
    });

    test('thousands carry one decimal and a lowercase k', () {
      expect(formatCompactCount(1000), '1.0k');
      expect(formatCompactCount(1843), '1.8k');
      expect(formatCompactCount(8400), '8.4k');
    });

    test('past ten thousand the decimal stops earning its place', () {
      expect(formatCompactCount(12400), '12k');
      expect(formatCompactCount(1284000), '1284k');
    });
  });
}
