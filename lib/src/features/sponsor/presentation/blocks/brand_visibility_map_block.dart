import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_previews.dart';

/// Where this brand shows up — the design's second state of the launch screen.
///
/// The mockup calls it a visibility map, and it maps **placements**, not
/// impressions: nothing on the platform counts a render, so a reach figure here
/// would be invented. What it can say truthfully is where the mark lands, in
/// the brand's own accent, and which of those surfaces exist today. The four
/// live ones are drawn as small previews rather than described, because a brand
/// deciding what it is buying should see it rather than read about it.
///
/// Before the event exists this is a preview; afterwards [tournamentId] turns
/// the three event placements into links to the thing itself.
class BrandVisibilityMap extends StatelessWidget {
  const BrandVisibilityMap({
    super.key,
    required this._brand,
    this.tournamentId,
  });

  final Brand _brand;

  /// The event that was just created, once there is one.
  final String? tournamentId;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.launch.visibility;
    final id = tournamentId;

    final tiles = <Widget>[
      _Placement(
        title: t.lobby,
        body: t.lobbyBody,
        preview: BrandLobbyRow(name: _brand.name, accent: _brand.accent),
        onOpen: id == null ? null : () => const TournamentsRoute().go(context),
      ),
      _Placement(
        title: t.header,
        body: t.headerBody,
        preview: BrandHeaderBand(name: _brand.name, accent: _brand.accent),
        onOpen: id == null ? null : () => TournamentRoute(id).go(context),
      ),
      _Placement(
        title: t.rail,
        body: t.railBody,
        preview: BrandRailCard(name: _brand.name, accent: _brand.accent),
        onOpen: id == null ? null : () => TournamentRoute(id).go(context),
      ),
      _Placement(
        title: t.hub,
        body: t.hubBody,
        preview: BrandHub(
          name: _brand.name,
          logoUrl: _brand.logoUrl,
          accent: _brand.accent,
        ),
        onOpen: () => SponsorRoute(_brand.slug).go(context),
      ),
      // Drawn, but not built. They ship as a stated roadmap rather than being
      // dropped: a brand deciding what to fund deserves to see what is coming
      // and must not mistake it for what it is getting.
      _Placement(title: t.watermark, body: t.watermarkBody, isLive: false),
      _Placement(title: t.winnerBadge, body: t.winnerBadgeBody, isLive: false),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Text(
          id == null
              ? t.title(brand: _brand.name)
              : t.titleLive(brand: _brand.name),
          style: AppText.h3,
        ),
        const SizedBox(height: 6),
        Text(t.subtitle, style: AppText.caption),
        const SizedBox(height: 16),
        // Wrapped rather than gridded: the bodies are different lengths and a
        // fixed aspect ratio clips whichever one the next brand name makes
        // longest. A run is as tall as its tallest tile and no taller.
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth > Breakpoints.phone ? 2 : 1;

            final tileWidth =
                (constraints.maxWidth - _gap * (columns - 1)) / columns;

            return Wrap(
              spacing: _gap,
              runSpacing: _gap,
              children: tiles
                  .map((tile) => SizedBox(width: tileWidth, child: tile))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  static const double _gap = 14;
}

class _Placement extends StatelessWidget {
  const _Placement({
    required this.title,
    required this.body,
    this.preview,
    this.onOpen,
    this.isLive = true,
  });

  final String title;
  final String body;
  final Widget? preview;
  final VoidCallback? onOpen;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.placements;
    final shown = preview;

    final card = SurfaceCard(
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
                child: Text(isLive ? t.live : t.planned),
              ),
            ],
          ),
          if (shown != null) ...[const SizedBox(height: 12), shown],
          const SizedBox(height: 10),
          Text(
            body,
            style: AppText.captionFaint.copyWith(
              color: isLive ? Palette.inkDim : Palette.inkFaint,
            ),
          ),
        ],
      ),
    );

    final open = onOpen;

    if (open == null) return card;

    return InkWell(borderRadius: AppRadii.brLg, onTap: open, child: card);
  }
}
