/// The live placements, drawn as small previews of the real surfaces.
///
/// Plain strings rather than a `Brand`: the launch page draws the brand about
/// to sponsor and the public pitch draws a sample one, and both must be the
/// same picture.
library;

import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The lobby's row, as the badge makes it look.
///
/// The badge is in the accent — or in the off-white when the accent is a navy
/// of its own and would not read on ours; the tint behind it stays the
/// brand's.
class BrandLobbyRow extends StatelessWidget {
  const BrandLobbyRow({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accentOf(accent);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.07),
        borderRadius: AppRadii.brSm,
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: .circle, color: tone),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              style: AppText.captionStrong,
              overflow: .ellipsis,
            ),
          ),
          Pill(
            background: tone.withValues(alpha: 0.16),
            foreground: accentInkOn(tone, Palette.navy2),
            child: Text(context.t.tournaments.row.sponsored),
          ),
        ],
      ),
    );
  }
}

/// The band across the top of the event's page: the wordmark and the event's
/// title on the brand's own colour, as the real header paints them.
///
/// Always the split band — the header a desktop shows — with the copy kept
/// on the accent, short of the hard stop: a title running across the edge
/// into the navy would read on neither.
class BrandHeaderBand extends StatelessWidget {
  const BrandHeaderBand({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accentOf(accent);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: brandBandGradient(tone, surface: Palette.navy3),
        borderRadius: AppRadii.brSm,
      ),
      child: Align(
        alignment: .centerLeft,
        child: FractionallySizedBox(
          widthFactor: brandBandStop,
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                name.toUpperCase(),
                style: AppText.brand.copyWith(
                  fontSize: 12,
                  letterSpacing: 1.6,
                  color: onAccentDim(tone),
                ),
                overflow: .ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                context.t.sponsor.placements.sampleEvent,
                style: AppText.captionStrong.copyWith(
                  fontSize: 12,
                  color: onAccent(tone),
                ),
                overflow: .ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card beside the arena chat.
class BrandRailCard extends StatelessWidget {
  const BrandRailCard({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accentOf(accent);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brSm,
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            context.t.tournaments.sponsorCard.title.toUpperCase(),
            style: AppText.label,
          ),
          const SizedBox(height: 6),
          Text(
            name.toUpperCase(),
            style: AppText.captionStrong.copyWith(
              color: tone,
              letterSpacing: 1.4,
            ),
            overflow: .ellipsis,
          ),
        ],
      ),
    );
  }
}

/// The public page every other placement points at.
class BrandHub extends StatelessWidget {
  const BrandHub({super.key, required this.name, this.logoUrl, this.accent});

  final String name;
  final String? logoUrl;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BrandLogo(name: name, logoUrl: logoUrl, accent: accent, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(name, style: AppText.captionStrong, overflow: .ellipsis),
        ),
      ],
    );
  }
}
