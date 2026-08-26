import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Three layers keep every game honest" — a teaser for the fair-play section,
/// with three accent-barred cards and a jump link down to the full breakdown.
class AntiCheatBlock extends StatelessWidget {
  const AntiCheatBlock({super.key, required this._onSeeFairPlay});

  final VoidCallback _onSeeFairPlay;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.antiCheat;

    final cards = <Widget>[
      LandingInfoCard(
        icon: Icons.auto_awesome_outlined,
        title: t.aiTitle,
        body: t.aiBody,
        topTag: t.aiTag,
        accentBar: true,
      ),
      LandingInfoCard(
        icon: Icons.groups_outlined,
        title: t.communityTitle,
        body: t.communityBody,
        topTag: t.communityTag,
        accentBar: true,
      ),
      LandingInfoCard(
        icon: Icons.gavel_outlined,
        title: t.reviewTitle,
        body: t.reviewBody,
        topTag: t.reviewTag,
        accentBar: true,
      ),
    ];

    return LandingSection(
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 280, maxColumns: 3, children: cards),
          const SizedBox(height: 34),
          Center(
            child: _MoreButton(label: t.more, onTap: _onSeeFairPlay),
          ),
        ],
      ),
    );
  }
}

/// The jump down to the full fair-play breakdown. A bordered gold CTA, as the
/// mockup draws it — a bare text link under three cards reads as a footnote.
class _MoreButton extends StatelessWidget {
  const _MoreButton({required this._label, required this._onTap});

  final String _label;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _onTap,
        behavior: .opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          decoration: BoxDecoration(
            color: Palette.yellowFill08,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Text(
            '$_label  →',
            style: AppText.bodyStrong.copyWith(
              fontSize: 15,
              color: Palette.yellow,
            ),
          ),
        ),
      ),
    );
  }
}
