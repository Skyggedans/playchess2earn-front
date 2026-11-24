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

  test('it is never hidden on a phone', () {
    expect(rule!.contains('display: none'), isFalse);
  });
}
