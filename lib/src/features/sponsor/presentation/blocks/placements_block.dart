import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Where a brand shows up — and, honestly, what of it exists today.
///
/// The design draws eight placements as though all eight were built. Four are;
/// four are not. They ship as one grid with a `planned` chip on the four,
/// rather than being quietly dropped: a brand deciding whether to sponsor
/// deserves to see the roadmap, and it must not mistake it for the product.
class PlacementsBlock extends StatelessWidget {
  const PlacementsBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.placements;

    final tiles = [
      _Placement(
        title: t.tournamentBranding,
        body: t.tournamentBrandingBody,
        isLive: true,
      ),
      _Placement(
        title: t.tournamentSidebar,
        body: t.tournamentSidebarBody,
        isLive: true,
      ),
      _Placement(title: t.sponsorPage, body: t.sponsorPageBody, isLive: true),
      _Placement(title: t.dashboard, body: t.dashboardBody, isLive: true),
      _Placement(
        title: t.boardWatermark,
        body: t.boardWatermarkBody,
        isLive: false,
      ),
      _Placement(title: t.winnerBadge, body: t.winnerBadgeBody, isLive: false),
      _Placement(title: t.puzzle, body: t.puzzleBody, isLive: false),
      _Placement(title: t.broadcast, body: t.broadcastBody, isLive: false),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.caption),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.isNarrowerThan(Breakpoints.phone)
                ? 1
                : constraints.isNarrowerThan(Breakpoints.desktop)
                ? 2
                : 3;

            return GridView.count(
              crossAxisCount: columns,
              childAspectRatio: 1.9,
              crossAxisSpacing: 18,
              mainAxisSpacing: 18,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: tiles,
            );
          },
        ),
      ],
    );
  }
}

class _Placement extends StatelessWidget {
  const _Placement({
    required this.title,
    required this.body,
    required this.isLive,
  });

  final String title;
  final String body;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.placements;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: AppText.label.copyWith(
                    color: isLive ? Palette.ink : Palette.inkFaint,
                  ),
                ),
              ),
              Pill(
                background: isLive ? null : Palette.navy3,
                foreground: isLive ? null : Palette.inkFaint,
                child: Text(isLive ? t.live : t.planned),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: Text(
              body,
              style: AppText.caption.copyWith(
                color: isLive ? Palette.inkDim : Palette.inkFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
