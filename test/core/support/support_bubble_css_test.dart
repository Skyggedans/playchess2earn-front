import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/support/support_chat.dart';

/// The floating chat button on a phone (EG-826): the full 64 px bubble sat
/// over the lobby rows' stake and Join and the create form's REC chip. It is
/// smaller and tucked closer to the edge there, still above the tab bar, and
/// still on the page — support stays one tap away.
void main() {
  final rule = RegExp(
    r'@media \(max-width: 720px\) \{(.*)\}\s*$',
    dotAll: true,
  ).firstMatch(supportBubblePhoneCss)?.group(1);

  double? px(String property) {
    final match = RegExp(
      r'\.woot-widget-bubble\.woot-elements--right\s*\{[^}]*?\b' +
          property +
          r':\s*(\d+)px',
    ).firstMatch(rule ?? '');

    return match == null ? null : double.parse(match.group(1)!);
  }

  test('the phone rule exists', () {
    expect(rule, isNotNull);
  });

  test('the bubble is at most 48 px on a phone', () {
    expect(px('width'), lessThanOrEqualTo(48));
    expect(px('height'), lessThanOrEqualTo(48));
  });

  test('it sits close to the edge', () {
    expect(px('right'), lessThanOrEqualTo(12));
  });

  test('and still clears the tab bar', () {
    expect(px('bottom'), greaterThanOrEqualTo(80));
  });

  // Chatwoot's own stylesheet loads after ours and pins the glyph with
  // `.woot-widget-bubble svg { width: 24px !important; margin: 20px
  // !important }`. A rule of the same weight loses to it on order, which left
  // a 24 px glyph 20 px in from the corner of a 48 px button — clipped in the
  // bottom-right (EG-834). Ours has to outrank it on specificity.
  test("the glyph rule outranks Chatwoot's own", () {
    final glyph = RegExp(r'([^{}]*\bsvg)\s*\{').firstMatch(rule ?? '');

    expect(glyph, isNotNull);

    final selector = glyph!.group(1)!.trim();

    expect(
      '.'.allMatches(selector).length,
      greaterThanOrEqualTo(2),
      reason: '"$selector" weighs no more than .woot-widget-bubble svg',
    );
  });

  test('it is never hidden on a phone', () {
    expect(rule!.contains('display: none'), isFalse);
  });
}
