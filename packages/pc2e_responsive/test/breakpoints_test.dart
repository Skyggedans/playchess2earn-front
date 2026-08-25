import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

void main() {
  test('the ladder is strictly ascending', () {
    const rungs = [
      Breakpoints.tinyPhone,
      Breakpoints.smallPhone,
      Breakpoints.phone,
      Breakpoints.tablet,
      Breakpoints.laptop,
      Breakpoints.desktop,
      Breakpoints.wide,
    ];

    final sorted = [...rungs]..sort();

    expect(rungs, sorted);
    expect(rungs.toSet(), hasLength(rungs.length));
  });

  test('isNarrowerThan follows the CSS max-width convention', () {
    const at = Breakpoints.laptop;

    expect(const BoxConstraints(maxWidth: at).isNarrowerThan(at), isTrue);
    expect(const BoxConstraints(maxWidth: at - 1).isNarrowerThan(at), isTrue);
    expect(const BoxConstraints(maxWidth: at + 1).isNarrowerThan(at), isFalse);
  });
}
