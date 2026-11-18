import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// What a tournament is, what it pays, and the one thing to do about it.
///
/// A sponsored event wears its brand: the header opens with a solid band in
/// the accent, and the title moves up into it. The body keeps the organizer's
/// credit and everything below — but not the trophy, which belongs beside a
/// title: the band carries the brand's logo, and a 46px glyph next to a
/// one-line credit is an orphan.
class TournamentHeroBlock extends StatelessWidget {
  const TournamentHeroBlock({
    super.key,
    required this._tournament,
    required this._cta,
    this._viewersNow,
  });

  final Tournament _tournament;
  final Widget _cta;

  /// People watching the arena's boards right now, when the page knows. It
  /// was only ever shown to the sponsor; a crowd is the event's to show.
  final int? _viewersNow;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (_tournament.isSponsored) _BrandBand(tournament: _tournament),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                if (_tournament.isSponsored)
                  _Organizer(tournament: _tournament)
                else
                  Row(
                    crossAxisAlignment: .start,
                    children: [
                      const GlyphBadge(
                        icon: Icons.emoji_events_rounded,
                        boxSize: 46,
                        iconSize: 24,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: .start,
                          children: [
                            _Title(tournament: _tournament, ink: Palette.ink),
                            const SizedBox(height: 4),
                            _Organizer(tournament: _tournament),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 16),
                _Chips(tournament: _tournament),
                const SizedBox(height: 20),
                // On a phone the mockup stacks the hero and gives the CTA
                // the full width. Inside a Wrap the button keeps its intrinsic
                // width and simply falls to the next line, which reads as an
                // afterthought rather than as the thing to do next.
                AdaptiveArea(
                  at: Breakpoints.phone,
                  narrow: (_) => Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      _Tile(child: _PrizeStat(tournament: _tournament)),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: .start,
                        children: [
                          Expanded(
                            child: _Tile(
                              child: _TimeStat(tournament: _tournament),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _Tile(
                              child: _PeopleStat(
                                tournament: _tournament,
                                viewersNow: _viewersNow,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(children: [Expanded(child: _cta)]),
                    ],
                  ),
                  // Three tiles of equal weight — what it pays, how long is
                  // left, who is here — and then the one thing to do. As bare
                  // columns of text the prize was a word and the people were a
                  // chip.
                  wide: (_) => Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: .start,
                    children: [
                      _Tile(child: _PrizeStat(tournament: _tournament)),
                      _Tile(child: _TimeStat(tournament: _tournament)),
                      _Tile(
                        child: _PeopleStat(
                          tournament: _tournament,
                          viewersNow: _viewersNow,
                        ),
                      ),
                      // As tall as a tile, so the button sits on their
                      // centre line whichever row of the wrap it lands in.
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: _tileHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: Align(
                            widthFactor: 1,
                            alignment: .centerLeft,
                            child: _cta,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The event's name, with the lock when it is private.
///
/// Drawn in the body for a plain event and inside the band for a sponsored
/// one, so it takes the ink that reads where it lands.
class _Title extends StatelessWidget {
  const _Title({required this.tournament, required this.ink});

  final Tournament tournament;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            tournament.name,
            style: AppText.h2.copyWith(color: ink),
            overflow: .ellipsis,
          ),
        ),
        if (tournament.visibility.isPrivate) ...[
          const SizedBox(width: 8),
          Icon(Icons.lock_rounded, size: 16, color: ink.withValues(alpha: 0.6)),
        ],
        // Rated or casual is already in the facts row; only a junior event
        // has something the row cannot say.
        if (tournament.eventClass == .youth) ...[
          const SizedBox(width: 10),
          EventClassChip(
            tournament.eventClass,
            key: E2eKeys.eventClassChip(tournament.id),
          ),
        ],
      ],
    );
  }
}

/// The organizer's credit, linking to their profile.
class _Organizer extends StatelessWidget {
  const _Organizer({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;

    return ProfileLink(
      nickname: tournament.organizer.nickname,
      child: Text(
        t.by(nickname: tournament.organizer.nickname),
        style: AppText.caption,
      ),
    );
  }
}

const double _bandPadding = 22;
const double _bandGap = 12;

/// The brand band: the sponsor's logo, wordmark and the event's title on the
/// accent, and the credit — badge, what the brand adds, the link to its page
/// — on the surface beyond the hard stop.
///
/// Wide, the accent covers the left 63% and the credit sits on the navy
/// third, so it keeps the accent-on-navy colours the rest of the page uses
/// for the brand. The credit is given exactly the navy third's width: a hard
/// stop is a visible edge, and a caption crossing it would read on neither
/// side. Narrow, the band goes solid and everything on it takes the ink that
/// reads on the accent.
///
/// Measured against what the band needs, not against the phone breakpoint:
/// the page's gutter comes from the window, so beside the chat rail a 1440px
/// desktop hands this band about 670px — well over [brandBandWrapWidth].
class _BrandBand extends StatelessWidget {
  const _BrandBand({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final accent = sponsorAccent(tournament.sponsorAccent);
    final slug = tournament.sponsorSlug;

    final band = LayoutBuilder(
      builder: (context, constraints) {
        final isSplit = constraints.maxWidth > brandBandWrapWidth;
        final brand = _BandBrand(tournament: tournament, accent: accent);

        final credit = _BandCredit(
          tournament: tournament,
          accent: accent,
          isOnAccent: !isSplit,
        );

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: _bandPadding,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            gradient: brandBandGradient(
              accent,
              isSplit: isSplit,
              surface: Palette.navy3,
            ),
          ),
          child: isSplit
              ? Row(
                  children: [
                    Expanded(child: brand),
                    const SizedBox(width: _bandGap),
                    SizedBox(
                      width:
                          constraints.maxWidth * (1 - brandBandStop) -
                          _bandPadding -
                          _bandGap,
                      child: credit,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: .start,
                  children: [brand, const SizedBox(height: 10), credit],
                ),
        );
      },
    );

    // Only a registered brand has a page. A credit-only sponsor is a name on
    // the header and nothing else, and a link that led nowhere would be worse
    // than no link.
    if (slug == null) return band;

    return SponsorImpression(
      brand: slug,
      placement: .tournamentHero,
      child: InkWell(
        onTap: () {
          reportSponsorClick(context, slug, .tournamentHero);
          SponsorRoute(slug).go(context);
        },
        child: band,
      ),
    );
  }
}

/// The brand's logo, its wordmark and, under the wordmark, the event's title
/// — the part of the band that always sits on the accent.
class _BandBrand extends StatelessWidget {
  const _BandBrand({required this.tournament, required this.accent});

  final Tournament tournament;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        BrandLogo(
          name: tournament.sponsorName!,
          logoUrl: tournament.sponsorLogoUrl,
          accent: tournament.sponsorAccent,
          size: 40,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                tournament.sponsorName!.toUpperCase(),
                style: AppText.brand.copyWith(
                  fontSize: 13,
                  letterSpacing: 1.6,
                  color: onAccentDim(accent),
                ),
              ),
              const SizedBox(height: 2),
              _Title(tournament: tournament, ink: onAccent(accent)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The badge, what the brand adds, and the way to its page.
///
/// Stacked to the right on the split band's navy third, in the accent — or in
/// the off-white when the accent is a navy of its own and would not read
/// there; wrapped in a line under the brand when the band is solid.
class _BandCredit extends StatelessWidget {
  const _BandCredit({
    required this.tournament,
    required this.accent,
    required this.isOnAccent,
  });

  final Tournament tournament;
  final Color accent;

  /// Whether the credit sits on the accent itself rather than on the surface
  /// beyond the stop — which decides the ink.
  final bool isOnAccent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final ink = isOnAccent
        ? onAccent(accent)
        : accentInkOn(accent, Palette.navy3);

    final dim = isOnAccent ? onAccentDim(accent) : AppText.caption.color;

    final parts = [
      Pill(
        background: ink.withValues(alpha: 0.16),
        foreground: ink,
        child: Text(context.t.tournaments.row.sponsored),
      ),
      if (tournament.prize.sponsorBoost > 0)
        Text(
          t.sponsorAdds(amount: formatMoney(tournament.prize.sponsorBoost)),
          style: AppText.caption.copyWith(color: dim),
          textAlign: isOnAccent ? .start : .end,
        ),
      if (tournament.sponsorSlug != null)
        Text(t.aboutSponsor, style: AppText.captionStrong.copyWith(color: ink)),
    ];

    if (isOnAccent) {
      return Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: .center,
        children: parts,
      );
    }

    return Column(
      crossAxisAlignment: .end,
      mainAxisSize: .min,
      children: [
        for (final (index, part) in parts.indexed) ...[
          if (index > 0) const SizedBox(height: 6),
          part,
        ],
      ],
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;

    final labels = <String>[
      '${formatTimeControl(tournament.timeBaseMs, tournament.timeIncrementMs)}'
          ' · ${tournament.speed.label(context)}',
      tournament.variant.label(context),
      '${t.hero.arena} · '
          '${tournament.isRated ? t.hero.rated : t.hero.casual}',
      formatDuration(Duration(minutes: tournament.durationMins)),
      ?formatRatingWindow(context, tournament.ratingMin, tournament.ratingMax),
      if (tournament.prize.entryFee > 0)
        '${t.hero.entry} ${formatMoney(tournament.prize.entryFee)}',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...labels.map((label) => _Chip(label: label)),
        // Recording is the one chip that owes an explanation: it is the only
        // condition that turns a camera on, and as a bare label it said what
        // was happening without saying what it meant.
        if (tournament.recordingMode != .off)
          _RecordingChip(mode: tournament.recordingMode),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(label, style: AppText.caption),
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
        ],
      ),
    );
  }
}

/// The REC chip, and what it actually turns on.
class _RecordingChip extends HookWidget {
  const _RecordingChip({required this.mode});

  final TournamentRecordingMode mode;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.detail;
    final controller = useMemoized(OverlayPortalController.new);
    final groupId = useMemoized(Object.new);

    final label = mode == .full ? t.recRequired : t.recOptional;

    return RawFlexDropDown(
      controller: controller,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, 6),
      buttonBuilder: (context, onTap) => TapRegion(
        groupId: groupId,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: _Chip(
              label: label,
              trailing: const Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: Palette.inkFaint,
              ),
            ),
          ),
        ),
      ),
      menuBuilder: (context, _) => TapRegion(
        groupId: groupId,
        onTapOutside: (_) => controller.hide(),
        child: DropdownCard(
          width: 320,
          title: t.recPopoverTitle,
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              _RecLine(icon: Icons.videocam_rounded, label: t.recPopoverCamera),
              _RecLine(
                icon: Icons.desktop_windows_rounded,
                label: t.recPopoverScreen,
              ),
              _RecLine(icon: Icons.mic_rounded, label: t.recPopoverMic),
              const SizedBox(height: 10),
              Text(
                mode == .full ? t.recPopoverRequired : t.recPopoverOptional,
                style: AppText.captionStrong,
              ),
              const SizedBox(height: 6),
              Text(t.recPopoverKept, style: AppText.captionFaint),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecLine extends StatelessWidget {
  const _RecLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Palette.yellow),
          const SizedBox(width: 8),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _PrizeStat extends StatelessWidget {
  const _PrizeStat({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;
    final prize = tournament.prize;

    // The pool already includes the brand's money; what it would have been
    // without it is the difference. A pool that is all boost has no smaller
    // pool to strike — a struck zero says nothing.
    final basePool = prize.pool - prize.sponsorBoost;
    final isBoosted = prize.sponsorBoost > 0 && basePool > 0;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(t.hero.prizePool.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        if (prize.pool > 0)
          Row(
            mainAxisSize: .min,
            children: [
              if (isBoosted) ...[
                Text(
                  formatMoney(basePool),
                  style: AppText.h3.copyWith(
                    color: Palette.inkFaint,
                    decoration: .lineThrough,
                    decorationColor: Palette.inkFaint,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: CoinAmount(
                  amount: formatMoney(prize.pool),
                  size: 20,
                  style: AppText.display.copyWith(fontSize: 26),
                ),
              ),
            ],
          )
        else
          Text(t.prizeModel.freeShort, style: AppText.h2),
        const SizedBox(height: 4),
        Text(formatPrizeNote(context, prize), style: AppText.captionFaint),
        if (prize.places.isNotEmpty) ...[
          const SizedBox(height: 6),
          // What the event pays is the reason somebody opens it; the ladder
          // used to be a strip inside the standings card.
          Text(
            prize.places
                .take(3)
                .map(
                  (it) =>
                      '${formatPlace(context, it.place)} '
                      '${formatMoney(it.amount)}',
                )
                .join(' · '),
            style: AppText.captionStrong,
          ),
        ],
        if (prize.isEscrowed) ...[
          const SizedBox(height: 6),
          Pill(
            child: Text(
              prize.model == .paidEntry
                  ? t.prizeModel.escrowEntries
                  : t.prizeModel.escrowFund,
            ),
          ),
        ],
      ],
    );
  }
}

/// The countdown, ticking between broadcasts.
///
/// The arena's frames arrive every few seconds and a scheduled tournament gets
/// none at all, so folding them in is not enough to move a second hand. The
/// server's stamp stays the truth; the local tick only carries it forward, and
/// resets whenever a fresher stamp lands. Same arrangement as
/// [TournamentBoard.remainingFor].
class _TimeStat extends HookWidget {
  const _TimeStat({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final seconds = useState(0);

    useInterval(() => seconds.value++, const Duration(seconds: 1));

    useEffect(() {
      seconds.value = 0;

      return null;
    }, [tournament.serverNow]);

    final now = tournament.serverNow.add(Duration(seconds: seconds.value));

    // The last two minutes of a running arena are the ones a place changes
    // hands in; the clock says so.
    final isClosing =
        tournament.status == .running &&
        tournament.endsAt.difference(now) <= const Duration(minutes: 2);

    final (label, value, sub) = switch (tournament.status) {
      .running || .finishing => (
        t.endsIn,
        formatCountdown(tournament.endsAt.difference(now)),
        t.boardsLive(count: tournament.boardsLive),
      ),
      .completed || .canceled => (
        t.statusLabel,
        formatStatus(context, tournament.status),
        '',
      ),
      .scheduled || .unknown => (
        t.startsIn,
        formatLead(context, tournament.startsAt.difference(now)),
        t.startsAt(
          at: formatClock(tournament.startsAt),
          duration: formatDuration(Duration(minutes: tournament.durationMins)),
        ),
      ),
    };

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(label.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppText.display.copyWith(
            fontSize: 30,
            color: isClosing ? Palette.red : null,
          ),
        ),
        if (sub.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(sub, style: AppText.captionFaint),
        ],
      ],
    );
  }
}

/// The least a header tile stands: its tallest content, the prize with its
/// ladder or the people with their spectators, so the three read as a row.
const double _tileHeight = 124;

/// One of the header's three facts, on a surface of its own.
class _Tile extends StatelessWidget {
  const _Tile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 168, minHeight: _tileHeight),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: child,
    );
  }
}

/// Who is here: the field, the people with the page open, and — while the
/// arena runs — the people watching its boards.
class _PeopleStat extends StatelessWidget {
  const _PeopleStat({required this.tournament, required this.viewersNow});

  final Tournament tournament;
  final int? viewersNow;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final watching = viewersNow ?? 0;

    final field = [
      t.ofCap(cap: tournament.maxPlayers),
      if (tournament.chatOnline > 0) t.hereNow(count: tournament.chatOnline),
    ].join(' · ');

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(t.players.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(
          '${tournament.playerCount}',
          style: AppText.display.copyWith(fontSize: 30),
        ),
        const SizedBox(height: 4),
        Text(field, style: AppText.captionFaint),
        if (watching > 0) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: .min,
            children: [
              const Icon(
                Icons.visibility_rounded,
                size: 13,
                color: Palette.green,
              ),
              const SizedBox(width: 5),
              Text(
                t.watching(count: watching),
                style: AppText.captionStrong.copyWith(color: Palette.green),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
