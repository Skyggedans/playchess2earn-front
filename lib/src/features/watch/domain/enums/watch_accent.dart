import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The colour the Watch hub picks out with.
///
/// Scoped to this screen on purpose. The mockup's swatch writes the accent at
/// the document root, but here `Palette.yellow` is a compile-time constant in
/// several hundred places and the app has exactly one theme — so this recolours
/// the hub's own accents and leaves the brand's gold buttons and coin glyphs
/// where they are.
enum WatchAccent {
  gold(Palette.yellow),
  green(Palette.green),
  pink(Palette.heartPink),
  blue(Palette.blue);

  const WatchAccent(this.color);

  final Color color;
}
