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

  test('the brand\'s pawn stands in the middle until the app draws', () {
    final start = index.indexOf('id="pc2e-splash"');

    expect(start, isNot(-1));

    final splash = index.substring(start, index.indexOf('</div>', start));

    // Drawn in the page itself: nothing to fetch, so it is there with the
    // first paint. It used to be `icons/Icon-192.png`, which was still the
    // Flutter template's own logo — every load opened on somebody else's mark.
    expect(splash, contains('<svg'));
    expect(splash, contains('#E3B172'));
    expect(splash, isNot(contains('Icon-192.png')));
  });

  test('no icon the site serves is still the Flutter template\'s', () {
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final template = Directory('$sdk/packages/flutter_tools/templates/app/web');

    // Where the SDK keeps the files `flutter create` copies in. Not found
    // means the SDK moved them, and this would then be comparing with nothing.
    expect(template.existsSync(), isTrue, reason: template.path);

    // The maskable pair is not here to compare with — the SDK takes those
    // from a package — and is drawn from the same pawn as these three.
    const icons = [
      'favicon.png.copy.tmpl',
      'icons/Icon-192.png.copy.tmpl',
      'icons/Icon-512.png.copy.tmpl',
    ];

    for (final icon in icons) {
      final ours = File('web/${icon.replaceAll('.copy.tmpl', '')}');
      final theirs = File('${template.path}/$icon');

      expect(theirs.existsSync(), isTrue, reason: theirs.path);
      expect(
        ours.readAsBytesSync(),
        isNot(equals(theirs.readAsBytesSync())),
        reason: '${ours.path} is the Flutter logo',
      );
    }
  });

  test('six piece silhouettes light up in turn under the mark, with a caption '
      'that moves on, and stand still for reduced motion (EG-880)', () {
    final start = index.indexOf('class="pc2e-pieces"');

    expect(start, isNot(-1));

    final pieces = index.substring(start, index.indexOf('</div>', start));

    // Drawn shapes, never the Unicode chess glyphs the brand rules out.
    expect('<svg'.allMatches(pieces).length, 6);
    expect(pieces, isNot(contains('♟')));
    expect(pieces, isNot(contains('♞')));
    expect(index, contains('@keyframes pc2e-light'));
    expect(index, contains('id="pc2e-splash-caption"'));
    expect(index, contains('Setting up the board'));
    expect(index, contains('prefers-reduced-motion: reduce'));
  });

  test('and leaves at the first frame, or a boot that fails would keep it', () {
    final gone = index.indexOf("getElementById('pc2e-splash')");

    expect(gone, isNot(-1));
    expect(index, contains("'flutter-first-frame'"));
  });
}
