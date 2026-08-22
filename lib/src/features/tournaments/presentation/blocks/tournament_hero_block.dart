import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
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
                Wrap(
                  spacing: 36,
                  runSpacing: 18,
                  crossAxisAlignment: .center,
                  children: [
                    _PrizeStat(tournament: _tournament),
                    _TimeStat(tournament: _tournament),
                    _cta,
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SponsorRibbon extends StatelessWidget {
  const _SponsorRibbon({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final accent = _accent(tournament.sponsorAccent) ?? Palette.yellow;

    final slug = tournament.sponsorSlug;

    final band = Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      color: accent.withValues(alpha: 0.16),
      child: Row(
        children: [
          Pill(child: Text(context.t.tournaments.row.sponsored)),
          const SizedBox(width: 12),
          Text(
            t.sponsoredBy(brand: tournament.sponsorName!.toUpperCase()),
            style: AppText.captionStrong.copyWith(color: accent),
          ),
          if (tournament.prize.sponsorBoost > 0) ...[
            const SizedBox(width: 12),
            Text(
              t.sponsorAdds(amount: formatMoney(tournament.prize.sponsorBoost)),
              style: AppText.caption,
            ),
          ],
          if (slug != null) ...[
            const Spacer(),
            Text(
              t.aboutSponsor,
              style: AppText.captionStrong.copyWith(color: accent),
            ),
          ],
        ],
      ),
    );

    // Only a registered brand has a page. A credit-only sponsor is a name on
    // the header and nothing else, and a link that led nowhere would be worse
    // than no link.
    if (slug == null) return band;

    return InkWell(onTap: () => SponsorRoute(slug).go(context), child: band);
  }

  /// The brand accent arrives as a `#rrggbb` string; anything else is ignored
  /// rather than rendered as a broken colour.
  static Color? _accent(String? hex) {
    if (hex == null || !hex.startsWith('#') || hex.length != 7) return null;

    final value = int.tryParse(hex.substring(1), radix: 16);

    return value == null ? null : Color(0xFF000000 | value);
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
      if (tournament.recordingMode == .full) t.detail.recRequired,
      if (tournament.recordingMode == .optional) t.detail.recOptional,
      if (tournament.prize.entryFee > 0)
        '${t.hero.entry} ${formatMoney(tournament.prize.entryFee)}',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: labels
          .map(
            (label) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Palette.navy3,
                borderRadius: AppRadii.brSm,
                border: Border.all(color: Palette.line),
              ),
              child: Text(label, style: AppText.caption),
            ),
          )
          .toList(),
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

class _TimeStat extends StatelessWidget {
  const _TimeStat({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;

    final (label, value, sub) = switch (tournament.status) {
      .running || .finishing => (
        t.endsIn,
        formatCountdown(tournament.untilEnd),
        t.boardsLive(count: tournament.boardsLive),
      ),
      .completed || .canceled => (
        t.statusLabel,
        formatStatus(context, tournament.status),
        '',
      ),
      .scheduled || .unknown => (
        t.startsIn,
        formatLead(context, tournament.untilStart),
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
