import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/text_styles.dart';

/// The two faces the app ships, and the fact that it ships them.
///
/// Body text used to come from `GoogleFonts.lato()`, which resolves to a
/// runtime-registered family and fetches the file over the network on first
/// paint. The .ttf files were already sitting in `fonts/` the whole time — this
/// pins that they are what the theme actually names, so a golden renders what
/// production renders.
void main() {
  test('body text is the bundled Lato, headings the bundled Vidaloka', () {
    expect(darkTheme.textTheme.bodyLarge?.fontFamily, uiFontFamily);
    expect(darkTheme.textTheme.bodyMedium?.fontFamily, uiFontFamily);
    expect(darkTheme.textTheme.titleLarge?.fontFamily, uiFontFamily);
    expect(darkTheme.textTheme.labelSmall?.fontFamily, uiFontFamily);

    expect(darkTheme.textTheme.headlineSmall?.fontFamily, displayFontFamily);
  });

  test('the bold tokens have a face to resolve into', () {
    // Lato ships no 800 file, so every w800 token resolves to Black (900) —
    // the same thing a browser does with the mockup's `font-weight: 800`.
    expect(AppText.captionStrong.fontWeight, FontWeight.w800);
    expect(AppText.label.fontWeight, FontWeight.w800);
  });
}
