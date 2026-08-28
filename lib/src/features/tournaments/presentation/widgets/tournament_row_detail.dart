import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The panel a schedule row expands into: what it pays, what it takes to
/// enter, and the way through to the tournament itself.
class TournamentRowDetail extends StatelessWidget {
  const TournamentRowDetail({
    super.key,
    required this._card,
    required this._onOpen,
  });

  final TournamentCard _card;
  final VoidCallback _onOpen;

  @override
  Widget build(BuildContext context) {
    return AdaptiveArea(
      at: Breakpoints.phone,
      // On a phone the detail is the bottom of the card it opened from, not a
      // second card floating under it: no gap, square top corners, and buttons
      // across the full width.
      narrow: (context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: const BoxDecoration(
          color: Palette.navy2,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
        ),
        child: _content(context, isNarrow: true),
      ),
      wide: (context) => Container(
        margin: const EdgeInsets.only(left: 3, top: 2, bottom: 6),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: const BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
        ),
        child: _content(context, isNarrow: false),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool isNarrow}) {
    final t = context.t.tournaments;

    return Column(
      crossAxisAlignment: .start,
      children: [
        if (_card.isSponsored) ...[
          _SponsorStrip(name: _card.sponsorName!, slug: _card.sponsorSlug),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 32,
          runSpacing: 14,
          crossAxisAlignment: .start,
          children: [
            _DetailColumn(
              title: t.detail.prizes,
              child: _card.prizes.isEmpty
                  ? Text(t.prizeModel.freeNote, style: AppText.bodyDim)
                  : _Podium(prizes: _card.prizes),
            ),
            _DetailColumn(
              title: t.detail.formatAndEntry,
              child: _EntryChips(card: _card),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (_card.isJoined)
              Text(
                t.row.youAreIn,
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              )
            else
              _Action(
                isStretched: isNarrow,
                child: GoldButton(
                  onPressed: _onOpen,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  child: Text(t.row.join),
                ),
              ),
            const SizedBox(width: 10),
            _Action(
              isStretched: isNarrow,
              child: GhostButton(
                onPressed: _onOpen,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                child: Text(t.openPage),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Full width on a phone, intrinsic everywhere else.
class _Action extends StatelessWidget {
  const _Action({required this._isStretched, required this._child});

  final bool _isStretched;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return _isStretched ? Expanded(child: _child) : _child;
  }
}

class _SponsorStrip extends StatelessWidget {
  const _SponsorStrip({required this.name, required this.slug});

  final String name;

  /// Null for a sponsor named in the copy but not registered as a brand —
  /// there is no page to send anyone to.
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final destination = slug;

    return Row(
      children: [
        Pill(child: Text(context.t.tournaments.row.sponsored)),
        const SizedBox(width: 10),
        Text(name.toUpperCase(), style: AppText.captionStrong),
        if (destination != null) ...[
          const Spacer(),
          TextButton(
            onPressed: () => SponsorRoute(destination).go(context),
            child: Text(
              context.t.tournaments.row.aboutSponsor,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailColumn extends StatelessWidget {
  const _DetailColumn({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(title.toUpperCase(), style: AppText.captionFaint),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.prizes});

  final List<double> prizes;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: prizes.indexed
          .map(
            (entry) => Row(
              mainAxisSize: .min,
              children: [
                Text(
                  formatPlace(context, entry.$1 + 1),
                  style: AppText.captionFaint,
                ),
                const SizedBox(width: 6),
                CoinAmount(amount: formatMoney(entry.$2), size: 12),
              ],
            ),
          )
          .toList(),
    );
  }
}

class _EntryChips extends StatelessWidget {
  const _EntryChips({required this.card});

  final TournamentCard card;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.detail;

    final chips = <String>[
      '${formatTimeControl(card.timeBaseMs, card.timeIncrementMs)} · '
          '${card.speed.label(context)}',
      card.variant.label(context),
      formatDuration(Duration(minutes: card.durationMins)),
      t.players(taken: card.playerCount, cap: card.maxPlayers),
      ?formatRatingWindow(context, card.ratingMin, card.ratingMax),
      if (card.minReputation > 0) t.reputation(min: card.minReputation),
      if (card.recordingMode == .full) t.recRequired,
      if (card.recordingMode == .optional) t.recOptional,
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: chips
          .map(
            (label) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
