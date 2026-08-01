import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The brand mark: the gold pawn that sits beside the wordmark, drawn from the
/// bundled piece SVG so it renders identically on every platform. A Unicode
/// pawn glyph (U+265F) falls back to a colour-emoji font on some platforms —
/// grey, a different design, and ignoring the gold tint — so we draw the vector
/// directly and tint it, mirroring the in-app board pieces.
///
/// [size] scales the whole mark, glow included, so a smaller wordmark (the
/// onboarding header) keeps the same optical weight as the app bar's.
class BrandPawn extends StatelessWidget {
  const BrandPawn({super.key, this.size = defaultSize});

  /// The size used by the app-bar wordmark (`MainLogo`).
  static const double defaultSize = 26;

  final double size;

  @override
  Widget build(BuildContext context) {
    final scale = size / defaultSize;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: .none,
        children: [
          // Soft gold glow, mirroring the old text shadow.
          Positioned(
            left: 0,
            top: 2 * scale,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: 3.5 * scale,
                sigmaY: 3.5 * scale,
              ),
              child: _Pawn(size: size, color: Palette.yellowGlow),
            ),
          ),
          _Pawn(size: size, color: Palette.yellow),
        ],
      ),
    );
  }
}

class _Pawn extends StatelessWidget {
  const _Pawn({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/P.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, .srcIn),
    );
  }
}
