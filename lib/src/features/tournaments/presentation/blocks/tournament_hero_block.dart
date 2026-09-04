import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// What a tournament is, what it pays, and the one thing to do about it.
class TournamentHeroBlock extends StatelessWidget {
  const TournamentHeroBlock({
    super.key,
    required this._tournament,
    required this._cta,
  });

  final Tournament _tournament;
  final Widget _cta;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;

    return SurfaceCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (_tournament.isSponsored) _SponsorRibbon(tournament: _tournament),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: .start,
              children: [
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  _tournament.name,
                                  style: AppText.h2,
                                  overflow: .ellipsis,
                                ),
                              ),
                              if (_tournament.visibility.isPrivate) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.lock_rounded,
                                  size: 16,
                                  color: Palette.inkFaint,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          ProfileLink(
                            nickname: _tournament.organizer.nickname,
                            child: Text(
                              t.by(nickname: _tournament.organizer.nickname),
                              style: AppText.caption,
                            ),
                          ),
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
                      Wrap(
                        spacing: 24,
                        runSpacing: 12,
                        crossAxisAlignment: .center,
                        children: [
                          _PrizeStat(tournament: _tournament),
                          _TimeStat(tournament: _tournament),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(children: [Expanded(child: _cta)]),
                    ],
                  ),
                  wide: (_) => Wrap(
                    spacing: 36,
                    runSpacing: 18,
                    crossAxisAlignment: .center,
                    children: [
                      _PrizeStat(tournament: _tournament),
                      _TimeStat(tournament: _tournament),
                      _cta,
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

/// The width below which the sponsor strip stacks. A phone hands it about
/// 314; the narrowest desktop column is more than twice that.
const double _ribbonWrapWidth = 480;

class _SponsorRibbon extends StatelessWidget {
  const _SponsorRibbon({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final accent = sponsorAccent(tournament.sponsorAccent);

    final slug = tournament.sponsorSlug;

    final credit = [
      Pill(child: Text(context.t.tournaments.row.sponsored)),
      Text(
        t.sponsoredBy(brand: tournament.sponsorName!.toUpperCase()),
        style: AppText.captionStrong.copyWith(color: accent),
      ),
      if (tournament.prize.sponsorBoost > 0)
        Text(
          t.sponsorAdds(amount: formatMoney(tournament.prize.sponsorBoost)),
          style: AppText.caption,
        ),
    ];

    final link = Text(
      t.aboutSponsor,
      style: AppText.captionStrong.copyWith(color: accent),
    );

    final band = Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      width: double.infinity,
      color: accent.withValues(alpha: 0.16),
      // Wide, the link sits at the far end of the strip. On a phone that Row
      // ran the brand straight into it — "NORDWINGAbout the sponsor →" — so
      // there it wraps onto its own line instead of overprinting the name it
      // belongs to.
      //
      // Measured against what the strip needs, not against the phone
      // breakpoint: the page's gutter comes from the window, so beside the
      // chat rail a 1440px desktop hands this strip about 670px — under that
      // breakpoint, with room to spare for both halves.
      child: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth <= _ribbonWrapWidth
            ? Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: .center,
                children: [...credit, if (slug != null) link],
              )
            : Row(
                children: [
                  for (final part in credit) ...[
                    part,
                    if (part != credit.last) const SizedBox(width: 12),
                  ],
                  if (slug != null) ...[const Spacer(), link],
                ],
              ),
      ),
    );

    // Only a registered brand has a page. A credit-only sponsor is a name on
    // the header and nothing else, and a link that led nowhere would be worse
    // than no link.
    if (slug == null) return band;

    return InkWell(onTap: () => SponsorRoute(slug).go(context), child: band);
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
      t.hero.field(taken: tournament.playerCount, cap: tournament.maxPlayers),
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

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(t.hero.prizePool.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        if (prize.pool > 0)
          CoinAmount(
            amount: formatMoney(prize.pool),
            size: 20,
            style: AppText.display.copyWith(fontSize: 26),
          )
        else
          Text(t.prizeModel.freeShort, style: AppText.h2),
        const SizedBox(height: 4),
        Text(formatPrizeNote(context, prize), style: AppText.captionFaint),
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
        Text(value, style: AppText.display.copyWith(fontSize: 26)),
        if (sub.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(sub, style: AppText.captionFaint),
        ],
      ],
    );
  }
}
