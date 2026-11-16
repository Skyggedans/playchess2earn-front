import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The brand mark: the gold ring around a chequered board that sits beside
/// the wordmark — the same drawing as `web/index.html`'s splash and the
/// favicon set, from `assets/svg/brand_mark.svg`.
///
/// [size] is the side of the square the mark fills, so a smaller wordmark (the
/// onboarding header, the footers) keeps the app bar's proportions.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = defaultSize});

  /// The size used by the app-bar wordmark (`MainLogo`).
  static const double defaultSize = PieceMark.defaultSize;

  /// Where the mark is drawn from; the splash in `web/index.html` inlines the
  /// same file so the two never disagree.
  static const String asset = 'assets/svg/brand_mark.svg';

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(asset, width: size, height: size);
  }
}
