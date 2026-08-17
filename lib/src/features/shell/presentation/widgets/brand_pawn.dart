import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The brand mark: the gold pawn that sits beside the wordmark — the shared
/// [PieceMark] under a soft gold glow.
///
/// [size] scales the whole mark, glow included, so a smaller wordmark (the
/// onboarding header) keeps the same optical weight as the app bar's.
class BrandPawn extends StatelessWidget {
  const BrandPawn({super.key, this.size = defaultSize});

  /// The size used by the app-bar wordmark (`MainLogo`).
  static const double defaultSize = PieceMark.defaultSize;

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
              child: PieceMark(
                role: .pawn,
                size: size,
                color: Palette.yellowGlow,
              ),
            ),
          ),
          PieceMark(role: .pawn, size: size),
        ],
      ),
    );
  }
}
