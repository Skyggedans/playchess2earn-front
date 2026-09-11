import 'package:flutter/material.dart';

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
