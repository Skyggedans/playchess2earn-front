/// Sample-only art for the public placement board.
///
/// Every preview draws the mockup's sample brand from the `placements.sample`
/// strings itself; only the brand name and the accent are passed in, so a tile
/// cannot show one brand's name over another's colour. The surfaces that also
/// exist for a real brand — the lobby row, the header band, the rail card, the
/// hub — come from `brand_previews.dart` and are only composed here.
library;

import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_previews.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/dotted_code_chip.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/opens_week_chart.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/reach_figure.dart';

/// The mockup's board squares — a wooden board, not the app's navy one, so the
/// watermark reads as a watermark rather than as another dark panel.
const Color _squareLight = Color(0xFFECE3D4);
const Color _squareDark = Color(0xFFB9A888);

/// The event's header band over the lobby's row.
class TournamentBrandingPreview extends StatelessWidget {
  const TournamentBrandingPreview({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ClipRRect(
          borderRadius: AppRadii.brSm,
          child: BrandHeaderBand(name: name, accent: accent),
        ),
        const SizedBox(height: 8),
        BrandLobbyRow(name: name, accent: accent),
      ],
    );
  }
}

/// The perk code as the brand page draws it, with what it is good for.
class PromoCodePreview extends StatelessWidget {
  const PromoCodePreview({super.key, this.accent});

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final s = context.t.sponsor.placements.sample;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        DottedCodeChip(code: s.code, tone: accentOf(accent)),
        const SizedBox(height: 6),
        Text(s.codeHint, style: AppText.captionMedium),
      ],
    );
  }
}

/// Five ranks of a board with the brand's name washed over them.
class BoardWatermarkPreview extends StatelessWidget {
  const BoardWatermarkPreview({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 184,
        child: ClipRRect(
          borderRadius: AppRadii.brSm,
          child: Stack(
            alignment: .center,
            children: [
              Column(
                mainAxisSize: .min,
                children: List.generate(
                  5,
                  (row) => Row(
                    children: List.generate(
                      8,
                      (column) => Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: ColoredBox(
                            color: (row + column).isEven
                                ? _squareLight
                                : _squareDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                name.toUpperCase(),
                style: AppText.display.copyWith(
                  fontSize: 13,
                  letterSpacing: 1.8,
                  color: Palette.navy3.withValues(alpha: 0.32),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A winner's profile line with the champion pill under the nickname.
class WinnerBadgePreview extends StatelessWidget {
  const WinnerBadgePreview({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.t.sponsor.placements.sample;

    return Row(
      crossAxisAlignment: .center,
      children: [
        TileAvatar(name: s.nickname, size: 36),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(s.nickname, style: AppText.captionStrong),
              const SizedBox(height: 4),
              _ChampionPill(label: s.champion),
            ],
          ),
        ),
      ],
    );
  }
}

/// The gold champion pill. A trophy icon rather than the mockup's 🏆: the
/// goldens have no emoji font, and neither do some of the hosts.
class _ChampionPill extends StatelessWidget {
  const _ChampionPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: const BoxDecoration(
        gradient: primaryGradient,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.emoji_events, size: 12, color: Palette.onPrimary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: AppText.badge.copyWith(fontSize: 11),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// The daily puzzle's card with the brand's name under the title.
class PuzzlePreview extends StatelessWidget {
  const PuzzlePreview({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final s = context.t.sponsor.placements.sample;

    return Row(
      crossAxisAlignment: .center,
      children: [
        // The vector piece, never the ♞ glyph: on Linux and Android the glyph
        // lands in a colour-emoji font and comes out grey.
        const PieceMark(role: .knight, size: 34),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(s.puzzle, style: AppText.captionStrong),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(
                  text: '${s.presentedBy} ',
                  style: AppText.captionMedium,
                  children: [
                    TextSpan(
                      text: name.toUpperCase(),
                      style: AppText.display.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.3,
                        color: accentOf(accent),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A stream's frame with the "presented by" bar under it.
class BroadcastPreview extends StatelessWidget {
  const BroadcastPreview({super.key, required this.name, this.accent});

  final String name;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final s = context.t.sponsor.placements.sample;
    final tone = accentOf(accent);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Container(
          height: 64,
          alignment: .topLeft,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: Palette.navy3,
            // A full border rather than three sides: a non-uniform Border
            // with a radius asserts.
            border: Border.all(color: Palette.line),
            borderRadius: const BorderRadius.vertical(top: AppRadii.sm),
          ),
          // A drawn dot rather than the mockup's ●: Lato has no glyph for it,
          // so a host without a fallback face — the goldens among them —
          // draws a box where the dot was.
          child: Row(
            mainAxisSize: .min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: Palette.red,
                  shape: .circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(s.onAir, style: AppText.label.copyWith(color: Palette.red)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: tone,
            borderRadius: const BorderRadius.vertical(bottom: AppRadii.sm),
          ),
          child: Text.rich(
            TextSpan(
              text: '${s.presentedBy} ',
              style: AppText.label.copyWith(
                color: onAccent(tone),
                letterSpacing: 0,
              ),
              children: [
                TextSpan(
                  text: name.toUpperCase(),
                  style: AppText.display.copyWith(
                    fontSize: 11,
                    letterSpacing: 1.3,
                    color: onAccent(tone),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The brand dashboard's four counters and its week of opens.
///
/// The platform's own figures — players, opens, entries, code copies — and
/// never the mockup's impressions or CTR: nothing here counts a render, so a
/// rate would have no denominator, and the pitch must not promise one.
class DashboardPreview extends StatelessWidget {
  const DashboardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.reach;

    final figures = <(String, String)>[
      ('2310', t.playersReached),
      ('11300', t.pageOpens),
      ('940', t.joins),
      ('612', t.perkCopies),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.isNarrowerThan(Breakpoints.phone);

        final counters = Wrap(
          spacing: 26,
          runSpacing: 12,
          children: [
            for (final figure in figures)
              ReachFigure(value: figure.$1, label: figure.$2),
          ],
        );

        final chart = Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [
            Text(t.opensWeek.toUpperCase(), style: AppText.label),
            const SizedBox(height: 6),
            const OpensWeekChart(opens: [62, 84, 48, 92, 70, 100, 78]),
          ],
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [counters, const SizedBox(height: 14), chart],
          );
        }

        return Row(
          crossAxisAlignment: .end,
          children: [
            Expanded(flex: 5, child: counters),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: chart),
          ],
        );
      },
    );
  }
}
