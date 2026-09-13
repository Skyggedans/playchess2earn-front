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
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The lobby's row, as the badge makes it look.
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
          Pill(child: Text(context.t.tournaments.row.sponsored)),
        ],
      ),
    );
  }
}

/// The band across the top of the event's page.
class BrandHeaderBand extends StatelessWidget {
  const BrandHeaderBand({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final tone = accentOf(accent);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: tone.withValues(alpha: 0.16),
      child: Row(
        children: [
          Pill(child: Text(context.t.tournaments.row.sponsored)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name.toUpperCase(),
              style: AppText.captionStrong.copyWith(
                color: tone,
                letterSpacing: 1.4,
              ),
              overflow: .ellipsis,
            ),
          ),
        ],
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
