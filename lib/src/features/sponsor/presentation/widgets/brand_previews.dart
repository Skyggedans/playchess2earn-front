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
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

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

/// The create wizard's sponsorship step, as the organizer meets it: the
/// brand's logo and the "+500 to pool" chip the step draws once a contribution
/// is set. The 500 is a sample, like the header band's sample title — the
/// real figure is the organizer's to type.
class BrandWizardStep extends StatelessWidget {
  const BrandWizardStep({
    super.key,
    required this.name,
    this.logoUrl,
    this.accent,
  });

  final String name;
  final String? logoUrl;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  /// The sample contribution the chip prints.
  static const double sampleAmount = 500;

  @override
  Widget build(BuildContext context) {
    final tone = accentOf(accent);
    final ink = accentInkOn(tone, Palette.navy1);

    return Row(
      children: [
        BrandLogo(name: name, logoUrl: logoUrl, accent: accent, size: 28),
        const SizedBox(width: 10),
        Pill(
          background: tone.withValues(alpha: 0.14),
          foreground: ink,
          child: Row(
            mainAxisSize: .min,
            children: [
              const Text('+'),
              const SizedBox(width: 1),
              // The mark is the coin, never a glyph in the template.
              Coin(size: 11, color: ink),
              const SizedBox(width: 2),
              Text(
                context.t.sponsor.launch.visibility.toPool(
                  amount: formatSponsorMoney(sampleAmount),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The hub as the brand's public page will draw it: who the brand is, three
/// totals and its events — the same rows [SponsorProfile] holds.
///
/// [stats] and the event lists are null or empty until the public page has
/// been read; the card is then just the brand and its standing, which is all
/// that is known, rather than totals of zero that nobody counted.
class BrandHubDetail extends StatelessWidget {
  const BrandHubDetail({
    super.key,
    required this.name,
    required this.categoryLabel,
    required this.isVerified,
    this.logoUrl,
    this.accent,
    this.stats,
    this.live = const [],
    this.upcoming = const [],
    this.past = const [],
  });

  final String name;
  final String? logoUrl;

  /// `#rrggbb`, or null for the house gold.
  final String? accent;

  /// The industry, already humanised.
  final String categoryLabel;
  final bool isVerified;
  final SponsorStats? stats;

  /// The events by where the page puts them, drawn in this order: live,
  /// then upcoming, then past.
  final List<SponsorEvent> live;
  final List<SponsorEvent> upcoming;
  final List<SponsorEvent> past;

  /// How many event rows the card draws; the page has the rest.
  static const int maxEvents = 4;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.launch.visibility;
    final totals = stats;

    final rows = [
      for (final event in live) (event, Palette.red),
      for (final event in upcoming) (event, Palette.yellow),
      for (final event in past) (event, Palette.inkFaint),
    ].take(maxEvents);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            BrandLogo(name: name, logoUrl: logoUrl, accent: accent, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(name, style: AppText.captionStrong, overflow: .ellipsis),
                  Text(
                    isVerified
                        ? t.hubVerified(industry: categoryLabel)
                        : categoryLabel,
                    style: AppText.captionFaint,
                    overflow: .ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (totals != null) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: .start,
            children: [
              _HubTotal(
                caption: t.totalPools,
                child: CoinAmount(
                  amount: formatSponsorMoney(totals.addedToPrizePools),
                  size: 12,
                  color: Palette.yellow,
                ),
              ),
              _HubTotal(
                caption: t.totalEvents,
                child: Text(
                  formatSponsorCount(totals.tournamentsSponsored),
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
              _HubTotal(
                caption: t.totalPlayers,
                child: Text(
                  formatSponsorCount(totals.playersReached),
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ],
          ),
        ],
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final (event, tone) in rows)
            _HubEventRow(event: event, tone: tone),
        ],
      ],
    );
  }
}

class _HubTotal extends StatelessWidget {
  const _HubTotal({required this.caption, required this.child});

  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          child,
          Text(caption, style: AppText.captionFaint, overflow: .ellipsis),
        ],
      ),
    );
  }
}

class _HubEventRow extends StatelessWidget {
  const _HubEventRow({required this.event, required this.tone});

  final SponsorEvent event;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          DecoratedBox(
            key: ValueKey('visibility-event-dot-${event.id}'),
            decoration: BoxDecoration(shape: .circle, color: tone),
            child: const SizedBox(width: 8, height: 8),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              event.name,
              style: AppText.caption,
              overflow: .ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A winner's profile line with the champion pill under the nickname.
///
/// The pill is the profile's own [WinnerBadge] (EG-763), not a drawing of it,
/// so what a brand is shown here is what its winners will carry. A preview is
/// art: the badge's tap, which leads to the brand's page, is held off.
class WinnerBadgePreview extends StatelessWidget {
  const WinnerBadgePreview({
    super.key,
    required this.name,
    required this.slug,
    required this.wonAt,
  });

  /// The brand the badge names.
  final String name;
  final String slug;

  /// When the win is dated: the badge prints its year.
  final DateTime wonAt;

  @override
  Widget build(BuildContext context) {
    final nickname = context.t.sponsor.placements.sample.nickname;

    return Row(
      crossAxisAlignment: .center,
      children: [
        TileAvatar(name: nickname, size: 36),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(nickname, style: AppText.captionStrong),
              const SizedBox(height: 4),
              IgnorePointer(
                child: WinnerBadge(
                  badge: UserWinnerBadge(
                    sponsorId: 0,
                    sponsorSlug: slug,
                    sponsorName: name,
                    place: 1,
                    wonAt: wonAt,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
