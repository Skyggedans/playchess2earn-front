import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What the browser paints before Flutter does (EG-733).
///
/// The page had no style of its own, so it was white from the first byte until
/// the engine's first frame, and then dark: a flash on every load. These are
/// presence checks, like the boot reporter's: `web/index.html` is a file
/// Flutter serves as it stands, and nothing else would notice the lines gone.
void main() {
  late String index;

  setUpAll(() {
    index = File('web/index.html').readAsStringSync();
  });

  test("the page is the theme's dark from its first paint", () {
    expect(index, contains('background: #0A0F29'));
    expect(index, contains('<meta name="theme-color" content="#0A0F29">'));
  });

  test('a mark stands in the middle until the app draws', () {
    expect(index, contains('id="pc2e-splash"'));
    expect(index, contains('icons/Icon-192.png'));
  });

  test('and leaves at the first frame, or a boot that fails would keep it', () {
    final gone = index.indexOf("getElementById('pc2e-splash')");

    expect(gone, isNot(-1));
    expect(index, contains("'flutter-first-frame'"));
  });
}
