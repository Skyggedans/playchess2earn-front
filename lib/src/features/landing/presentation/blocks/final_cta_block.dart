import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Ready to play for real?" — the closing call to action.
class FinalCtaBlock extends StatelessWidget {
  const FinalCtaBlock({
    super.key,
    required this._onStart,
    required this._onWatch,
  });

  final VoidCallback _onStart;
  final VoidCallback _onWatch;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.finalCta;

    return LandingSection(
      deep: true,
      maxWidth: 820,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -.6),
          radius: 1.1,
          colors: [Palette.yellowFill12, Palette.navy0],
          stops: [0, .7],
        ),
      ),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: t.titleLead),
                  goldSpan(t.titleAccent),
                ],
              ),
              textAlign: TextAlign.center,
              style: AppText.display.copyWith(
                fontSize: constraints.isNarrowerThan(Breakpoints.phone)
                    ? 38
                    : 64,
                height: 1.05,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            t.body,
            textAlign: TextAlign.center,
            style: AppText.bodyDim.copyWith(fontSize: 17, height: 1.6),
          ),
          const SizedBox(height: 28),
          LandingCtaButtons(
            startLabel: t.ctaStart,
            watchLabel: t.ctaWatch,
            onStart: _onStart,
            onWatch: _onWatch,
          ),
          const SizedBox(height: 22),
          Text(
            t.finePrint,
            textAlign: TextAlign.center,
            style: AppText.captionFaint,
          ),
        ],
      ),
    );
  }
}
