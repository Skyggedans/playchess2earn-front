import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_previews.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/placement_previews.dart';

/// Where a brand shows up — and, honestly, what of it exists today.
///
/// The list, its order and the live flag come from the server, so the page and
/// the product cannot disagree the day a placement ships. The copy and the
/// preview art stay here, keyed by id: an id this build has no picture for is
/// skipped rather than drawn blank, and the ones that are not built yet ship
/// with a `planned` chip rather than being dropped — a brand deciding whether
/// to sponsor deserves to see the roadmap, and must not mistake it for the
/// product.
class PlacementsBlock extends StatelessWidget {
  const PlacementsBlock({super.key, required this.placements});

  final List<SponsorPlacement> placements;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.placements;

    final tiles = <(_PlacementKind, bool)>[
      for (final placement in placements)
        if (_PlacementKind.fromId(placement.id) case final kind?)
          (kind, placement.isLive),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.caption),
        const SizedBox(height: 20),
        // Wrapped rather than gridded: the previews and the captions are
        // different heights and a fixed aspect ratio clips whichever one the
        // next translation makes longest. A run is as tall as its tallest tile
        // and no taller.
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.isNarrowerThan(Breakpoints.phone)
                ? 1
                : constraints.isNarrowerThan(Breakpoints.desktop)
                ? 2
                : 3;

            final tileWidth =
                (constraints.maxWidth - _gap * (columns - 1)) / columns;

            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final (kind, isLive) in tiles)
                  SizedBox(
                    key: ValueKey('placement-${kind.name}'),
                    width: kind.isWide ? constraints.maxWidth : tileWidth,
                    child: _PlacementTile(kind: kind, isLive: isLive),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  static const double _gap = 16;
}

/// The placements this build can draw. The server's ids are these names.
enum _PlacementKind {
  tournamentBranding,
  tournamentSidebar,
  sponsorPage,
  promoCodes,
  boardWatermark,
  winnerBadge,
  puzzle,
  broadcast,
  dashboard;

  static _PlacementKind? fromId(String id) => values.asNameMap()[id];

  /// The dashboard spans the row: four figures and a chart do not fit a third.
  bool get isWide => this == .dashboard;
}

class _PlacementTile extends StatelessWidget {
  const _PlacementTile({required this.kind, required this.isLive});

  final _PlacementKind kind;
  final bool isLive;

  /// The mockup's sample brand accent, a lime the house gold is not.
  static const String _sampleAccent = '#c9d645';

  /// The mockup's sample brand's page, which the sample badge would lead to.
  static const String _sampleSlug = 'nordwing';

  /// The mockup's "Champion '26" — a fixed date, so the sample does not age.
  static final DateTime _sampleWonAt = DateTime(2026, 4);

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.placements;
    final brand = t.sample.brand;

    final (title, body) = switch (kind) {
      .tournamentBranding => (t.tournamentBranding, t.tournamentBrandingBody),
      .tournamentSidebar => (t.tournamentSidebar, t.tournamentSidebarBody),
      .sponsorPage => (t.sponsorPage, t.sponsorPageBody),
      .promoCodes => (t.promoCodes, t.promoCodesBody),
      .boardWatermark => (t.boardWatermark, t.boardWatermarkBody),
      .winnerBadge => (t.winnerBadge, t.winnerBadgeBody),
      .puzzle => (t.puzzle, t.puzzleBody),
      .broadcast => (t.broadcast, t.broadcastBody),
      .dashboard => (t.dashboard, t.dashboardBody),
    };

    // The word on the chip when the placement is live, instead of "live".
    final highlight = switch (kind) {
      .promoCodes => t.trackable,
      .dashboard => t.selfServe,
      _ => null,
    };

    final chip = !isLive ? t.planned : highlight ?? t.live;

    final Widget preview = switch (kind) {
      .tournamentBranding => TournamentBrandingPreview(
        name: brand,
        accent: _sampleAccent,
      ),
      .tournamentSidebar => BrandRailCard(name: brand, accent: _sampleAccent),
      .sponsorPage => BrandHub(name: brand, accent: _sampleAccent),
      .promoCodes => const PromoCodePreview(accent: _sampleAccent),
      .boardWatermark => BoardWatermarkPreview(name: brand),
      .winnerBadge => WinnerBadgePreview(
        name: brand,
        slug: _sampleSlug,
        wonAt: _sampleWonAt,
      ),
      .puzzle => PuzzlePreview(name: brand, accent: _sampleAccent),
      .broadcast => BroadcastPreview(name: brand, accent: _sampleAccent),
      .dashboard => const DashboardPreview(),
    };

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      color: isLive ? null : Palette.navy2,
      child: Column(
        crossAxisAlignment: .stretch,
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
                child: Text(chip),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Opacity(opacity: isLive ? 1 : 0.55, child: preview),
          const SizedBox(height: 10),
          Text(
            body,
            style: AppText.caption.copyWith(
              color: isLive ? Palette.inkDim : Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}
