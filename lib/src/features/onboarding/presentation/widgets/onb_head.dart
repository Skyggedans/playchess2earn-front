import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The wizard header (mockup `OnbHead`): a three-column bar — the gold brand
/// wordmark on the left, a centered segmented progress bar with a "STEP n OF N"
/// label, and a "Skip setup" shortcut on the right that fast-forwards to the
/// final step. The side columns are equal-width [Expanded]s so the progress
/// stays optically centered regardless of the logo / skip widths.
class OnbHead extends StatelessWidget {
  const OnbHead({
    super.key,
    required this.step,
    required this.total,
    required this.showSkip,
    required this.onSkip,
  });

  final int step;
  final int total;
  final bool showSkip;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.isNarrowerThan(Breakpoints.tablet);

        return Padding(
          padding: EdgeInsets.fromLTRB(
            isNarrow ? 24 : 56,
            22,
            isNarrow ? 24 : 56,
            6,
          ),
          child: Row(
            children: [
              const Expanded(
                child: Align(alignment: .centerLeft, child: _Wordmark()),
              ),
              _Progress(step: step, total: total),
              Expanded(
                child: Align(
                  alignment: .centerRight,
                  child: Opacity(
                    opacity: showSkip ? 1 : 0,
                    child: TextButton(
                      onPressed: showSkip ? onSkip : null,
                      child: Text(
                        t.skip,
                        style: AppText.captionMedium.copyWith(
                          color: Palette.inkFaint,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The wizard's brand mark: the shared gold [BrandPawn] followed by the
/// wordmark. The onboarding mockup inverts the app-bar colouring — the label is
/// gold with the "2" in ink — so it draws its own text instead of reusing
/// [MainLogo], and it stays untappable: the wizard owns navigation.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  static const double _pawnSize = 23;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return Row(
      mainAxisSize: .min,
      crossAxisAlignment: .baseline,
      textBaseline: .alphabetic,
      spacing: 9,
      children: [
        const Baseline(
          baseline: _pawnSize,
          baselineType: .alphabetic,
          child: BrandPawn(size: _pawnSize),
        ),
        // Flexible so a cramped viewport ellipsizes the label instead of
        // overflowing the header row — the pawn always stays visible.
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: t.brandLead),
                TextSpan(
                  text: t.brandAccent,
                  style: const TextStyle(color: Palette.ink),
                ),
                TextSpan(text: t.brandTail),
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.display.copyWith(
              fontSize: 20,
              letterSpacing: 0.4,
              color: Palette.yellow,
            ),
          ),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final t = context.t.onboarding.shell;

    return Column(
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisSize: .min,
          children: List.generate(
            total,
            (i) => Container(
              width: 52,
              height: 4,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 6),
              decoration: BoxDecoration(
                color: i <= step ? Palette.yellow : Palette.navy3,
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.stepOf(n: step + 1, total: total).toUpperCase(),
          style: AppText.statusLabel.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }
}
