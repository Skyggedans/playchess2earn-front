import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// States what actually protects a staked session.
///
/// The copy is deliberately narrower than the mockup's "caught cheating =
/// instant full refund to you": that is a contractual promise with no system
/// behind it yet. What is claimed here is what the server really does — validate
/// every move, withhold the solution, and time the session itself.
class FairPlayBanner extends StatelessWidget {
  const FairPlayBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.fairPlay;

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
      child: Row(
        crossAxisAlignment: .center,
        children: [
          const GlyphBadge(icon: Icons.verified_user_outlined),
          const SizedBox(width: 14),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${t.title} ', style: AppText.bodyBold),
                  TextSpan(text: t.body, style: AppText.bodyDim),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
