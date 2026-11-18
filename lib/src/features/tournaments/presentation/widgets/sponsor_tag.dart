import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';

/// `spf-dot` — the 8px dot in the brand's accent that opens a sponsored row.
class BrandDot extends StatelessWidget {
  const BrandDot({super.key, required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(shape: .circle, color: accent),
    );
  }
}

/// `spf-tag` — the Sponsored pill in the brand's accent.
///
/// A registered brand has a page here, and the tag is the way to it: a link
/// of its own inside a row that otherwise expands as one. A credit-only
/// sponsor — a name the organizer typed — gets the tag and no link, because a
/// link leading nowhere would say the organizer bought something they did not.
///
/// [isCounted] marks the lobby's tags as the brand's lobby placement
/// (EG-785); the launch page's preview of a row leaves it off.
class SponsorTag extends StatelessWidget {
  const SponsorTag({
    super.key,
    required this.accent,
    required this.slug,
    this.isCounted = false,
  });

  final Color accent;
  final String? slug;

  /// Whether drawing and following this tag count for the brand.
  final bool isCounted;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.row;
    final slug = this.slug;

    // The row sits on the sponsored group's card, and a dark accent would
    // vanish into it: the wash keeps the brand, the ink stays readable.
    final pill = Pill(
      background: accent.withValues(alpha: 0.16),
      foreground: accentInkOn(accent, Palette.navy2),
      child: Text(t.sponsored),
    );

    if (slug == null) return pill;

    final tag = Tooltip(
      message: t.aboutSponsor,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        onTap: () {
          if (isCounted) reportSponsorClick(context, slug, .lobbyRow);

          SponsorRoute(slug).go(context);
        },
        child: pill,
      ),
    );

    if (!isCounted) return tag;

    return SponsorImpression(brand: slug, placement: .lobbyRow, child: tag);
  }
}
