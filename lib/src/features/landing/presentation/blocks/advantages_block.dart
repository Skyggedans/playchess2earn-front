import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "A casino turned inside out — built on honesty and control." Four advantages,
/// each with a bottom tag.
class AdvantagesBlock extends StatelessWidget {
  const AdvantagesBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.advantages;

    final cards = <Widget>[
      LandingInfoCard(
        icon: Icons.psychology_outlined,
        title: t.skillTitle,
        body: t.skillBody,
        tag: t.skillTag,
      ),
      LandingInfoCard(
        icon: Icons.verified_user_outlined,
        title: t.fairTitle,
        body: t.fairBody,
        tag: t.fairTag,
        tagMuted: true,
      ),
      LandingInfoCard(
        icon: Icons.monetization_on_outlined,
        title: t.payTitle,
        body: t.payBody,
        tag: t.payTag,
      ),
      LandingInfoCard(
        icon: Icons.visibility_outlined,
        title: t.watchTitle,
        body: t.watchBody,
        tag: t.watchTag,
      ),
    ];

    return LandingSection(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
            ],
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 240, maxColumns: 4, children: cards),
        ],
      ),
    );
  }
}
