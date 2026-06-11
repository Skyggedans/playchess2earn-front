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

  /// Bold heading that titles a form field block.
  static const TextStyle fieldLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: .3,
    color: Palette.ink,
  );

  /// Bold body text — names and emphasized values.
  static const TextStyle bodyStrong = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    color: Palette.ink,
  );

  /// Secondary 13px metadata text.
  static const TextStyle caption = TextStyle(
    fontSize: 13,
    color: Palette.inkDim,
  );

  /// Bold 13px label on primary ink.
  static const TextStyle captionStrong = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: Palette.ink,
  );

  /// Medium-weight 13px secondary text.
  static const TextStyle captionMedium = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: Palette.inkDim,
  );

  /// Small bold label for a primary-coloured badge chip.
  static const TextStyle badge = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    color: Palette.onPrimary,
  );

  /// Small medium-weight presence/status label.
  static const TextStyle statusLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: Palette.inkFaint,
  );

  /// Faint de-emphasized helper text.
  static const TextStyle captionFaint = TextStyle(
    fontSize: 12,
    color: Palette.inkFaint,
  );
}
