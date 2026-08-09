import 'dart:math' as math;

import 'package:flutter/material.dart';

/// WCAG contrast maths, shared by the theme tests.
///
/// The theme keeps producing the same class of bug: a text style that never
/// names a colour, so Material falls back to black and the text disappears into
/// the navy. Asserting contrast rather than a hex value catches that while
/// still letting the palette move.

/// WCAG AA for body text.
const double minimumContrast = 4.5;

/// AA's floor for large or bold text — and the line below which anything stops
/// being readable at all.
const double minimumLargeTextContrast = 3;

/// Flattens a translucent colour onto what sits behind it, because contrast is
/// a property of what actually reaches the eye.
Color over(Color top, Color bottom) {
  final a = top.a;

  return Color.from(
    alpha: 1,
    red: top.r * a + bottom.r * (1 - a),
    green: top.g * a + bottom.g * (1 - a),
    blue: top.b * a + bottom.b * (1 - a),
  );
}

/// WCAG relative-luminance contrast ratio, 1 (identical) to 21 (black/white).
double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);

  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _luminance(Color color) =>
    0.2126 * _channel(color.r) +
    0.7152 * _channel(color.g) +
    0.0722 * _channel(color.b);

double _channel(double value) => value <= 0.03928
    ? value / 12.92
    : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
