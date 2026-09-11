import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';

/// States what actually protects a staked session, and links to the page that
/// says how.
///
/// The copy is deliberately narrower than the mockup's "caught cheating =
/// instant full refund to you": that is a contractual promise with no system
/// behind it yet. What is claimed here is what the server really does — validate
/// every move, withhold the solution, and time the session itself — and the
/// link leads to [FairPlayRoute], where the same restraint is applied at length.
///
/// On the phone frame the banner wraps the way `.fx-mobile .fairplay-banner`
/// does: the shield and the link share the first row, the link pushed to the
/// right edge, and the text takes a full row beneath them. A single row would
/// squeeze the text into whatever the two fixed ends leave, which at 390 is a
/// column of four-word lines.
class FairPlayBanner extends StatelessWidget {
  const FairPlayBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.fairPlay;

    const shield = GlyphBadge(icon: Icons.verified_user_outlined);

    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${t.title} ', style: AppText.bodyBold),
          TextSpan(text: t.body, style: AppText.bodyDim),
        ],
      ),
    );

    final link = _HowItWorksLink(
      label: '${t.link} →',
      onTap: () => const FairPlayRoute().go(context),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        // `linear-gradient(180deg, green@8%, navy2@40%)` over the page — the
        // banner is the one green thing on a gold-and-navy screen, and a flat
        // navy fill was throwing that away.
        gradient: const LinearGradient(
          begin: .topCenter,
          end: .bottomCenter,
          colors: [Palette.greenFill08, Palette.navy2],
        ),
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.greenBorder),
      ),
      child: HubFrame.isPhone(context)
          ? Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(children: [shield, const Spacer(), link]),
                const SizedBox(height: 8),
                text,
              ],
            )
          : Row(
              crossAxisAlignment: .center,
              children: [
                shield,
                const SizedBox(width: 14),
                Expanded(child: text),
                const SizedBox(width: 14),
                link,
              ],
            ),
    );
  }
}

/// The banner's `.fp-link`: bold gold, never wrapped, and a hand cursor on the
/// web — it is the one thing on the banner that does something.
///
/// The glyphs are 13 px tall; a thumb is not. The hit box is grown to the same
/// 44 the live cards give their Join, and made opaque so the empty part counts
/// — the text keeps its size and its place at the edge, only the target grows.
/// Width is left alone: the label is already wider than a fingertip.
class _HowItWorksLink extends StatelessWidget {
  const _HowItWorksLink({required this.label, required this.onTap});

  /// The shortest a tap target gets on the hub (`GradientButton.minHeight`).
  static const double minTapHeight = 44;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minTapHeight),
          child: Center(
            child: Text(
              label,
              softWrap: false,
              style: AppText.actionStrong.copyWith(
                fontSize: 13,
                color: Palette.yellow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
