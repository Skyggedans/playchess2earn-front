import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';

/// One row of the lobby schedule.
///
/// The whole row is the tap target and expands the detail panel; the call to
/// action on the right is a label, not a second button — a row that both
/// expands and navigates from two places is a row people mis-tap.
///
/// The one exception is the sponsor tag. A sponsored row is washed in the
/// brand's accent, starts with the brand's dot and wears the tag in the same
/// colour — and when the brand has a page here, the tag is the way through
/// to it. That link is the placement a sponsorship buys in the lobby, so it
/// has to be pressable on its own; it is small and says what it does.
class TournamentRow extends StatelessWidget {
  const TournamentRow({
    super.key,
    required this._card,
    required this._onTap,
    this._isOpen = false,
  });

  final TournamentCard _card;
  final VoidCallback _onTap;
  final bool _isOpen;

  @override
  Widget build(BuildContext context) {
    final tone = speedTone(_card.speed);
    final isPast = _card.hasEnded;

    // The brand's wash beats the running-now wash: two tints on one row would
    // read as a third colour nobody chose, and the status chip already says
    // what is live.
    final accent = _card.isSponsored
        ? sponsorAccent(_card.sponsorAccent)
        : null;

    return InkWell(
      onTap: _onTap,
      borderRadius: AppRadii.brMd,
      child: Opacity(
        opacity: isPast ? 0.55 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color:
                accent?.withValues(alpha: 0.07) ??
                (_card.isRunningNow ? Palette.yellowFill08 : null),
            borderRadius: AppRadii.brMd,
            border: Border(left: BorderSide(color: tone, width: 3)),
          ),
          // On a phone the eight columns do not fit and never will, so the row
          // becomes a card: name and status first, the numbers underneath.
          child: AdaptiveArea(
            at: Breakpoints.phone,
            narrow: (_) =>
                _CompactBody(card: _card, accent: accent, isOpen: _isOpen),
            wide: (_) => Row(
              children: [
                SizedBox(
                  width: 108,
                  child: Text(
                    formatTimeRange(_card.startsAt, _card.endsAt),
                    style: AppText.captionMedium,
                  ),
                ),
                SpeedGlyph(speed: _card.speed),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      if (accent != null) ...[
                        _BrandDot(accent: accent),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          _card.name,
                          style: AppText.bodyBold,
                          overflow: .ellipsis,
                        ),
                      ),
                      if (_card.visibility.isPrivate) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.lock_rounded,
                          size: 13,
                          color: Palette.inkFaint,
                        ),
                      ],
                      if (accent != null) ...[
                        const SizedBox(width: 8),
                        _SponsorTag(accent: accent, slug: _card.sponsorSlug),
                      ],
                    ],
                  ),
                ),
                _StatusChip(status: _card.status),
                if (_card.prizePool > 0) ...[
                  const SizedBox(width: 12),
                  CoinAmount(amount: formatMoney(_card.prizePool), size: 13),
                ],
                const SizedBox(width: 12),
                _MetaCell(
                  icon: Icons.sports_esports_rounded,
                  label: formatTimeControl(
                    _card.timeBaseMs,
                    _card.timeIncrementMs,
                  ),
                ),
                const SizedBox(width: 12),
                _MetaCell(
                  icon: Icons.schedule_rounded,
                  label: formatDuration(Duration(minutes: _card.durationMins)),
                ),
                const SizedBox(width: 12),
                _MetaCell(
                  icon: Icons.person_rounded,
                  label: '${_card.playerCount}',
                  isHighlighted: _card.isJoined,
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 74,
                  child: Text(
                    _ctaLabel(context, _card),
                    textAlign: .end,
                    style: AppText.captionStrong.copyWith(
                      color: _card.isJoined
                          ? Palette.yellow
                          : Palette.blueBright,
                    ),
                  ),
                ),
                Icon(
                  _isOpen
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: Palette.inkFaint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _ctaLabel(BuildContext context, TournamentCard card) {
    final t = context.t.tournaments.row;

    if (card.hasEnded) return t.review;

    if (card.isJoined) return t.joined;

    if (card.isRunningNow) return t.watch;

    return t.join;
  }
}

/// The same row on a phone: what it is and when, then the numbers.
class _CompactBody extends StatelessWidget {
  const _CompactBody({
    required this.card,
    required this.accent,
    required this.isOpen,
  });

  final TournamentCard card;

  /// The sponsor's colour, or null for a row nobody sponsors.
  final Color? accent;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            SpeedGlyph(speed: card.speed, size: 16),
            const SizedBox(width: 8),
            if (accent != null) ...[
              _BrandDot(accent: accent),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                card.name,
                style: AppText.bodyBold,
                overflow: .ellipsis,
              ),
            ),
            if (card.visibility.isPrivate)
              const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.lock_rounded,
                  size: 13,
                  color: Palette.inkFaint,
                ),
              ),
            Icon(
              isOpen
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 20,
              color: Palette.inkFaint,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            // The clock gives way first: a phone card inside the sponsored
            // group leaves this line under 270px, and the chip and the prize
            // are the facts a glance is after. It is the only flexible child
            // of its own row, so it keeps its full text whenever that fits.
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      formatTimeRange(card.startsAt, card.endsAt),
                      style: AppText.captionMedium,
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _StatusChip(status: card.status),
                ],
              ),
            ),
            if (card.prizePool > 0)
              CoinAmount(amount: formatMoney(card.prizePool), size: 12),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            // Three meta cells and a call to action do not fit a 390px phone
            // in one line, so the numbers wrap and the CTA keeps its corner.
            Expanded(
              child: Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _MetaCell(
                    icon: Icons.sports_esports_rounded,
                    label: formatTimeControl(
                      card.timeBaseMs,
                      card.timeIncrementMs,
                    ),
                  ),
                  _MetaCell(
                    icon: Icons.schedule_rounded,
                    label: formatDuration(Duration(minutes: card.durationMins)),
                  ),
                  _MetaCell(
                    icon: Icons.person_rounded,
                    label: '${card.playerCount}',
                    isHighlighted: card.isJoined,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (accent != null) ...[
          const SizedBox(height: 6),
          _SponsorTag(accent: accent, slug: card.sponsorSlug),
        ],
        // The mockup's fourth line: the call to action across the whole card.
        // It used to be a label in the corner of the meta row, which on a phone
        // is where you put something you do not expect to be pressed.
        const SizedBox(height: 10),
        _CardCta(card: card),
      ],
    );
  }
}

/// `lr-cta` — the card's own full-width action.
///
/// Gold to enter, green to watch what is running, muted for an event that has
/// been and gone, outlined once you are in.
class _CardCta extends StatelessWidget {
  const _CardCta({required this.card});

  final TournamentCard card;

  @override
  Widget build(BuildContext context) {
    final label = TournamentRow._ctaLabel(context, card);

    final (background, foreground, border) = switch (card) {
      _ when card.isJoined => (
        Palette.yellowFill14,
        Palette.yellow,
        Palette.lineStrong,
      ),
      _ when card.hasEnded => (Palette.navy3, Palette.inkDim, Palette.line),
      _ when card.isRunningNow => (Palette.green, Palette.navy0, null),
      _ => (Palette.yellow, Palette.onPrimary, null),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10),
      alignment: .center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadii.brSm,
        border: border == null ? null : Border.all(color: border),
      ),
      child: Text(
        label,
        style: AppText.captionStrong.copyWith(fontSize: 14, color: foreground),
      ),
    );
  }
}

/// The 8px brand mark before the name — the same dot the brand's own preview
/// promises it in the lobby.
class _BrandDot extends StatelessWidget {
  const _BrandDot({required this.accent});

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
class _SponsorTag extends StatelessWidget {
  const _SponsorTag({required this.accent, required this.slug});

  final Color accent;
  final String? slug;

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

    return Tooltip(
      message: t.aboutSponsor,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        onTap: () => SponsorRoute(slug).go(context),
        child: pill,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final TournamentStatus status;

  @override
  Widget build(BuildContext context) {
    final tone = statusTone(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.14),
        borderRadius: AppRadii.brSm,
      ),
      child: Text(
        formatStatus(context, status),
        style: AppText.badge.copyWith(color: tone),
      ),
    );
  }
}

class _MetaCell extends StatelessWidget {
  const _MetaCell({
    required this.icon,
    required this.label,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String label;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final color = isHighlighted ? Palette.yellow : Palette.inkDim;

    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(label, style: AppText.caption.copyWith(color: color)),
      ],
    );
  }
}
