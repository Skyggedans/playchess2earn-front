import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

void main() {
  test('fromWidth buckets each boundary into the wider class', () {
    expect(WindowSizeClass.fromWidth(0), WindowSizeClass.compact);
    expect(WindowSizeClass.fromWidth(599), WindowSizeClass.compact);
    expect(WindowSizeClass.fromWidth(600), WindowSizeClass.medium);
    expect(WindowSizeClass.fromWidth(839), WindowSizeClass.medium);
    expect(WindowSizeClass.fromWidth(840), WindowSizeClass.expanded);
    expect(WindowSizeClass.fromWidth(1199), WindowSizeClass.expanded);
    expect(WindowSizeClass.fromWidth(1200), WindowSizeClass.large);
  });

  test('isCompact and isWide agree with the buckets', () {
    expect(WindowSizeClass.compact.isCompact, isTrue);
    expect(WindowSizeClass.medium.isCompact, isFalse);

    expect(WindowSizeClass.compact.isWide, isFalse);
    expect(WindowSizeClass.medium.isWide, isFalse);
    expect(WindowSizeClass.expanded.isWide, isTrue);
    expect(WindowSizeClass.large.isWide, isTrue);
  });
}
