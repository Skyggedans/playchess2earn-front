import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';

/// Display serif for headings — the bundled Vidaloka (declared in pubspec as
/// the 'Roboto Vidaloka' family), matching the mockup's --font-display.
const String displayFontFamily = 'Roboto Vidaloka';

/// Body sans for everything else — the bundled Lato, matching the mockup's
/// --font-ui. Shipped as an asset rather than fetched at runtime, so the first
/// frame draws in the real face and a golden renders what production renders.
///
/// The family declares 100/300/400/700/900 (plus italics) and no 800, which is
/// deliberate: the w800 tokens below resolve to Black exactly as the browser
/// resolves the mockup's `font-weight: 800` against the same five files.
const String uiFontFamily = 'Lato';

/// Shared heading/body text styles used across screens.
abstract final class AppText {
  static const TextStyle display = TextStyle(
    fontFamily: displayFontFamily,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
    height: 1.12,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    color: Palette.ink,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: displayFontFamily,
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

  /// Bold 14px name/title text — nicknames, menu rows.
  static const TextStyle bodyBold = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: Palette.ink,
  );

  /// Bold 16px heading that titles a dropdown/menu card.
  static const TextStyle menuTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: Palette.ink,
  );

  /// Compact 12px emphasized status line.
  static const TextStyle status = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: Palette.ink,
  );

  /// Bold 15px inline action text (accept / decline).
  static const TextStyle actionStrong = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    color: Palette.ink,
  );

  /// Gold pill label (ratings and similar chips).
  static const TextStyle pill = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    color: Palette.yellow,
  );

  /// The brand wordmark in the app bar.
  static const TextStyle brand = TextStyle(
    fontFamily: displayFontFamily,
    fontSize: 23,
    letterSpacing: 0.3,
    color: Palette.ink,
  );
}
