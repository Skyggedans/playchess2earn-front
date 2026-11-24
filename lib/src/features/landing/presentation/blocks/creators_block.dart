import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "For streamers, clubs & brands" (EG-816): a community runs its own
/// tournaments, arenas and challenges; a brand takes placements in tournaments
/// and the lobby, a public page and its impression and click figures. Leads to
/// the brands' page and to the tournaments.
class CreatorsBlock extends StatelessWidget {
  const CreatorsBlock({
    super.key,
    required this._onOpenSponsors,
    required this._onOpenTournaments,
  });

  final VoidCallback _onOpenSponsors;
  final VoidCallback _onOpenTournaments;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.creators;

    final cards = <Widget>[
      LandingInfoCard(
        icon: Icons.live_tv_outlined,
        title: t.streamersTitle,
        body: t.streamersBody,
        tag: t.streamersTag,
        accentBar: true,
      ),
      LandingInfoCard(
        icon: Icons.campaign_outlined,
        title: t.brandsTitle,
        body: t.brandsBody,
        tag: t.brandsTag,
        accentBar: true,
        highlight: true,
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
            lede: t.lede,
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 300, maxColumns: 2, children: cards),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              GoldButton(onPressed: _onOpenSponsors, child: Text(t.ctaBrands)),
              GhostButton(
                onPressed: _onOpenTournaments,
                child: Text(t.ctaTournaments),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
