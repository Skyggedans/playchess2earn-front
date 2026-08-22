import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// What the brand actually reached.
///
/// The design's dashboard has an impressions cell and a click-through rate.
/// Neither is here, and the card says why in as many words: nothing on the
/// platform counts a render, so a rate has no denominator. Printing a number we
/// cannot measure onto a surface a brand pays for is the one thing this card
/// must not do — so it prints the absence instead.
class BrandReachBlock extends StatelessWidget {
  const BrandReachBlock({super.key, required this.stats});

  final SponsorStats stats;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.reach;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  value: '${stats.playersReached}',
                  label: t.playersReached,
                ),
              ),
              Expanded(
                child: _Figure(
                  value: '${stats.tournamentsSponsored}',
                  label: t.tournaments,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(t.noImpressions, style: AppText.captionFaint),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        FittedBox(
          fit: .scaleDown,
          alignment: .centerLeft,
          child: Text(value, style: AppText.h2.copyWith(color: Palette.yellow)),
        ),
        const SizedBox(height: 4),
        Text(label.toUpperCase(), style: AppText.label),
      ],
    );
  }
}
