import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';

/// Display serif (Vidaloka in the mockup; Georgia fallback) for headings.
const String kDisplayFontFamily = 'Georgia';

/// Shared heading/body text styles used across screens.
abstract final class AppText {
  static const TextStyle display = TextStyle(
    fontFamily: kDisplayFontFamily,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
    height: 1.12,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: kDisplayFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: kDisplayFontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
  );

  static const TextStyle body = TextStyle(fontSize: 14, color: Palette.ink);

  static const TextStyle bodyDim = TextStyle(
    fontSize: 14,
    color: Palette.inkDim,
    height: 1.5,
  );

  static const TextStyle label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: .4,
    color: Palette.inkDim,
  );
}
