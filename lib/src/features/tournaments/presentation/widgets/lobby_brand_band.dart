import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// `spf-band` — the brand's band over its rows in the lobby: wordmark on the
/// accent, a caption on what stays of the surface, a link to the brand's page.
///
/// The lobby group draws one per brand; the launch page's seventh step draws
/// one over the event it just created. Both must be the same picture.
///
/// Only the lobby's counts as the brand's lobby placement (EG-785):
/// [isCounted] is set there and nowhere else, so the brand looking at its own
/// launch page is not an impression.
class LobbyBrandBand extends StatelessWidget {
  const LobbyBrandBand({
    super.key,
    required this.name,
    required this.accent,
    required this.slug,
    required this.caption,
    this.isCounted = false,
  });

  final String name;

  /// `#rrggbb`, or null for a brand that never chose one.
  final String? accent;

  /// Null for a credit-only sponsor, which has no page.
  final String? slug;

  /// The event's name, or how many events the brand has on the board.
  final String caption;

  /// Whether drawing and following this band count for the brand.
  final bool isCounted;

  static const double _padding = 12;
  static const double _gap = 10;
  static const double _captionMinWidth = 120;

  @override
  Widget build(BuildContext context) {
    final accent = sponsorAccent(this.accent);
    final slug = this.slug;

    // Only a registered brand has a page. A credit-only sponsor is a name on
    // the band and nothing else, and a band that led nowhere would be worse
    // than one that stays put.
    final band = InkWell(
      key: slug == null ? null : E2eKeys.lobbyBrandBand(slug),
      borderRadius: AppRadii.brSm,
      onTap: slug == null
          ? null
          : () {
              if (isCounted) reportSponsorClick(context, slug, .lobbyRow);

              SponsorRoute(slug).go(context);
            },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isSplit = constraints.maxWidth > brandBandWrapWidth;
          final inner = constraints.maxWidth - 2 * _padding;
          final copyWidth = isSplit ? inner * brandBandStop : inner;

          return Container(
            padding: const EdgeInsets.symmetric(
              horizontal: _padding,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              gradient: brandBandGradient(
                accent,
                isSplit: isSplit,
                surface: Palette.navy3,
              ),
              borderRadius: AppRadii.brSm,
            ),
            child: Align(
              alignment: .centerLeft,
              child: SizedBox(
                width: copyWidth,
                child: Row(
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(
                          0,
                          copyWidth - _gap - _captionMinWidth,
                        ),
                      ),
                      child: Text(
                        name.toUpperCase(),
                        style: AppText.brand.copyWith(
                          fontSize: 13,
                          letterSpacing: 1.6,
                          color: onAccentDim(accent),
                        ),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Text(
                        caption,
                        style: AppText.captionStrong.copyWith(
                          color: onAccent(accent),
                        ),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (slug == null || !isCounted) return band;

    return SponsorImpression(brand: slug, placement: .lobbyRow, child: band);
  }
}
