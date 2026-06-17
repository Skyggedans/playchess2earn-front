import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

class MainLogo extends ConsumerWidget {
  const MainLogo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final title = context.t.common.appTitle;
    final accentIndex = title.indexOf('2');

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => router.go('/'),
        child: Row(
          mainAxisSize: .min,
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          spacing: 10,
          children: [
            const Baseline(
              baseline: _BrandPawn.size,
              baselineType: .alphabetic,
              child: _BrandPawn(),
            ),
            Text.rich(
              accentIndex < 0
                  ? TextSpan(text: title)
                  : TextSpan(
                      children: [
                        TextSpan(text: title.substring(0, accentIndex)),
                        TextSpan(
                          text: title[accentIndex],
                          style: const TextStyle(color: Palette.yellow),
                        ),
                        TextSpan(text: title.substring(accentIndex + 1)),
                      ],
                    ),
              style: AppText.brand,
            ),
          ],
        ),
      ),
    );
  }
}

/// The brand mark: the gold pawn beside the wordmark, drawn from the bundled
/// piece SVG so it renders identically on every platform. A Unicode pawn glyph
/// (U+265F) falls back to a colour-emoji font on some platforms — grey, a
/// different design, and ignoring the gold tint — so we draw the vector
/// directly and tint it, mirroring the in-app board pieces.
class _BrandPawn extends StatelessWidget {
  const _BrandPawn();

  static const double size = 26;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: .none,
        children: [
          // Soft gold glow, mirroring the old text shadow.
          Positioned(
            left: 0,
            top: 2,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
              child: _pawn(Palette.yellowGlow),
            ),
          ),
          _pawn(Palette.yellow),
        ],
      ),
    );
  }

  Widget _pawn(Color color) => SvgPicture.asset(
    'assets/svg/P.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, .srcIn),
  );
}
