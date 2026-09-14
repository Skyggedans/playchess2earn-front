import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';

extension ColorBrightness on Color {
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));

    return hslDark.toColor();
  }

  Color lighten([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(this);

    final hslLight = hsl.withLightness(
      (hsl.lightness + amount).clamp(0.0, 1.0),
    );

    return hslLight.toColor();
  }
}

MaterialColor getMaterialColor(Color color) {
  final Map<int, Color> shades = {
    50: color.darken(0.5),
    100: color.darken(0.4),
    200: color.darken(0.3),
    300: color.darken(0.2),
    400: color.darken(0.1),
    500: color,
    600: color.lighten(0.05),
    700: color.lighten(0.1),
    800: color.lighten(0.15),
    900: color.lighten(0.2),
  };

  return MaterialColor(color.toARGB32(), shades);
}

MaterialColor lerpMaterialColor(
  MaterialColor color,
  MaterialColor other,
  double t,
) {
  final Map<int, Color> shades = {
    50: Color.lerp(color[50], other[50], t)!,
    100: Color.lerp(color[100], other[100], t)!,
    200: Color.lerp(color[200], other[200], t)!,
    300: Color.lerp(color[300], other[300], t)!,
    400: Color.lerp(color[400], other[400], t)!,
    500: Color.lerp(color, other, t)!,
    600: Color.lerp(color[600], other[600], t)!,
    700: Color.lerp(color[700], other[700], t)!,
    800: Color.lerp(color[800], other[800], t)!,
    900: Color.lerp(color[900], other[900], t)!,
  };

  return MaterialColor(color.toARGB32(), shades);
}

/// Parses a `#rrggbb` colour — a brand accent, a theme override, anything
/// stored as text.
///
/// Anything malformed returns null rather than a broken colour: a half-parsed
/// hex paints a worse surface than no colour at all, and the caller always has
/// a house default to fall back on.
Color? parseHexColor(String? hex) {
  if (hex == null || !hex.startsWith('#') || hex.length != 7) return null;

  final value = int.tryParse(hex.substring(1), radix: 16);

  return value == null ? null : Color(0xFF000000 | value);
}

/// Text that stays readable on [background].
///
/// The design's hero paints dark navy text on a lime block, which works because
/// lime is light. A brand picks its own accent, and a dark one would leave the
/// wordmark unreadable — so the foreground follows the accent's luminance
/// rather than being hardcoded to match one example brand.
Color onAccent(Color background) =>
    background.computeLuminance() > 0.5 ? Palette.navy0 : Palette.ink;

/// The same, softened for secondary copy.
Color onAccentDim(Color background) =>
    onAccent(background).withValues(alpha: 0.75);

/// The readable ink for text painted ON [background]: navy or off-white,
/// whichever contrasts more (WCAG 2 ratio).
///
/// Unlike [onAccent] it decides by contrast, not by a luminance split, so a
/// mid-tone like the house gold gets a dark letter. The split at 0.5 is wrong
/// for anything between roughly 0.17 and 0.5: navy already beats off-white
/// there by a wide margin, and off-white on the house gold is 1.6:1.
Color inkOn(Color background) =>
    _contrastRatio(Palette.navy0, background) >=
        _contrastRatio(Palette.ink, background)
    ? Palette.navy0
    : Palette.ink;

/// A brand's accent as ink on [surface] — or, when the accent itself does not
/// read there, the ink that does.
///
/// The sponsor surfaces write the brand's name, its badge and its link in the
/// accent on navy, and a brand may well pick a navy of its own: painted on
/// ours it is a shape, not a word. The floor is AA's for large text, 3:1 —
/// below it nothing reads at any size, and above it the brand keeps its
/// colour, which is the point of the accent.
Color accentInkOn(Color accent, Color surface) =>
    _contrastRatio(accent, surface) >= _accentInkFloor
    ? accent
    : inkOn(surface);

/// WCAG AA for large or bold text.
const double _accentInkFloor = 3;

/// WCAG 2 contrast: the lighter luminance over the darker, each lifted by
/// 0.05 so black on black is 1:1 rather than a division by zero.
double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();

  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Where the brand band's accent stops and the surface takes over.
const double brandBandStop = 0.63;

/// The width below which a brand band goes solid: the right third has nothing
/// in it that a phone could not stack underneath. A phone hands a band about
/// 314; the narrowest desktop column is more than twice that.
const double brandBandWrapWidth = 480;

/// The brand band: the accent painted flat across the left 63%, [surface]
/// taking the rest — a hard stop rather than a fade, so whatever sits on the
/// band sits on one colour and stays legible. The sponsor page's hero, the
/// event header, the lobby group and the launch page's previews all draw it
/// from here, so a brand sees one band wherever it looks.
///
/// [surface] is what the tail is painted in: the page surface under the
/// sponsor page's hero, and a raised navy for the small bands that sit on a
/// card — on the card's own colour the tail would vanish, and the band would
/// read as a chip that stops short rather than a band with a hard edge.
///
/// [isSplit] false runs the accent edge to edge, for a band too narrow for
/// the split to mean anything.
LinearGradient brandBandGradient(
  Color accent, {
  bool isSplit = true,
  Color surface = Palette.navy2,
}) => LinearGradient(
  begin: const Alignment(-1, -0.35),
  end: const Alignment(1, 0.35),
  colors: [accent, accent, surface],
  stops: isSplit ? const [0, brandBandStop, brandBandStop] : const [0, 1, 1],
);
