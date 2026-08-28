import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The empty sponsor placement, offered rather than left blank.
///
/// Deliberately not a [SurfaceCard]: the mockup draws a dashed gold outline, so
/// it reads as a space waiting to be filled rather than as another panel of
/// content. Shown only where there is no brand — an event that already has one
/// has nothing to sell.
class SponsorSlotBlock extends StatelessWidget {
  const SponsorSlotBlock({super.key, this._from = 250});

  /// The entry price the copy names, in coins.
  final double _from;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.sponsorSlot;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.yellowFill08,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.lineStrong, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          // Not the Unicode knight: that range falls back to a colour-emoji
          // font and renders a grey 3-D piece with the gold tint ignored.
          const PieceMark(role: .knight, size: 26),
          const SizedBox(height: 8),
          Text(t.title, style: AppText.h3),
          const SizedBox(height: 8),
          Text(
            t.body(from: formatMoney(_from)),
            style: AppText.captionFaint,
          ),
          const SizedBox(height: 14),
          GoldButton(
            onPressed: () => const SponsorsRoute().go(context),
            child: Text(t.action),
          ),
        ],
      ),
    );
  }
}
