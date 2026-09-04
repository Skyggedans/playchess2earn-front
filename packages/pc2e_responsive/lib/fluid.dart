import 'package:flutter/widgets.dart';

/// A CSS `clamp(min, <vw>vw, max)` font ramp.
///
/// The mockups size their headings against the viewport rather than in steps —
/// `.hp-hero h1` is `clamp(30px, 3.4vw, 42px)` and `.mission h2` is
/// `clamp(28px, 3.6vw, 44px)`. Expressing that as two fixed sizes either side of
/// a breakpoint is what makes a 40px headline sit on a 390 phone.
@immutable
class FontRamp {
  const FontRamp({required this.min, required this.vw, required this.max});

  /// Floor of the ramp, in logical pixels.
  final double min;

  /// Percent of the viewport width the size tracks between [min] and [max].
  final double vw;

  /// Ceiling of the ramp, in logical pixels.
  final double max;

  /// The size this ramp resolves to on a viewport [width] wide.
  double sizeFor(double width) => (width * vw / 100).clamp(min, max);
}

/// Viewport-driven sizing for a [TextStyle] token.
///
/// Both methods read the *window* ([MediaQuery.sizeOf]), never a
/// [LayoutBuilder]'s `maxWidth`. CSS `vw` is the viewport by definition, and a
/// heading that shrank because it happens to sit in a narrow pane of a wide
/// desktop is a different bug from the one this fixes.
///
/// Start from an `AppText` token and let these supply the size — they are a
/// `copyWith(fontSize:)` that knows the ladder, not a new style.
extension ResponsiveTextStyle on TextStyle {
  /// Resolves [ramp] against the window.
  ///
  /// [narrower] takes over at or below [at], mirroring a mockup that re-declares
  /// its `clamp()` inside a second media query rather than scaling one ramp all
  /// the way down. Both must be given for the swap to happen.
  TextStyle ramped(
    BuildContext context,
    FontRamp ramp, {
    double? at,
    FontRamp? narrower,
  }) {
    final width = MediaQuery.sizeOf(context).width;
    final isNarrow = at != null && narrower != null && width <= at;

    return copyWith(fontSize: (isNarrow ? narrower : ramp).sizeFor(width));
  }

  /// One size at or below [at], the token's own above it.
  ///
  /// The CSS step, not a ramp: `.why-head h3` and its siblings drop 24 → 21 at
  /// `≤680` and hold either side of it.
  TextStyle sizedAt(
    BuildContext context, {
    required double at,
    required double narrow,
  }) {
    final width = MediaQuery.sizeOf(context).width;

    return width <= at ? copyWith(fontSize: narrow) : this;
  }
}
