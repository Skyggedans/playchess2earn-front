import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';

/// Where the viewer stands, and what it is currently worth.
///
/// Shown only while the arena is live and the viewer is in it. Before the start
/// there is nothing to stand on; afterwards the standings carry the final word.
class MyPositionBlock extends StatelessWidget {
  const MyPositionBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.arena;
    final me = _tournament.me;

    if (me == null) return const SizedBox.shrink();

    final gap = me.pointsToPrizeZone;
    final chance = me.prizeChance;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(t.myPosition, style: AppText.h3),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: _Stats(tournament: _tournament, me: me, gap: gap),
              ),
              if (chance != null) ...[
                const SizedBox(width: 20),
                _PrizeChance(chance: chance, ifWin: me.prizeChanceIfWin),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// The figures the card is really about.
class _Stats extends ConsumerWidget {
  const _Stats({required this.tournament, required this.me, required this.gap});

  final Tournament tournament;
  final TournamentMe me;
  final int? gap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.arena;

    // Read off the viewer's own standings row rather than carried on
    // `TournamentMe`: the scores are already on every row of the table,
    // including this one, and a second copy on the wire would be a second
    // thing to keep in step.
    final lastScores =
        ref
            .watch(tournamentStandingsProvider(tournament.id, 0))
            .value
            ?.items
            .where((it) => it.isMe)
            .firstOrNull
            ?.lastScores ??
        const <int>[];

    return Wrap(
      spacing: 40,
      runSpacing: 18,
      children: [
        _Stat(
          label: t.rank,
          value: '#${me.rank ?? me.seed ?? '—'}',
          note: t.outOf(field: tournament.playerCount),
        ),
        _Stat(label: t.points, value: '${me.points}'),
        if (lastScores.isNotEmpty)
          _Stat(label: t.lastGames, value: '', chips: lastScores),
        if (me.prize > 0)
          _Stat(
            label: t.onCourseFor,
            value: formatMoney(me.prize),
            tone: Palette.yellow,
          )
        else if (gap != null)
          _Stat(
            label: t.toReachPrizes,
            value: t.pointsShort(points: gap!),
          ),
      ],
    );
  }
}

/// The dial from the mockup — labelled as an estimate, because that is what it
/// is: the server projects the player's own pace onto the time left and weighs
/// it against the points between them and the paying places. It is not a
/// probability anybody has computed, and the caption says so.
class _PrizeChance extends StatelessWidget {
  const _PrizeChance({required this.chance, required this.ifWin});

  final int chance;
  final int? ifWin;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.arena;
    // Clamped at the boundary rather than trusted: the arc sweeps by fraction,
    // so a server sending 150 would draw more than a full circle.
    final percent = chance.clamp(0, 100);

    return Column(
      mainAxisSize: .min,
      children: [
        Ring(
          pct: percent / 100,
          color: Palette.yellow,
          label: '$percent%',
          size: 92,
          stroke: 8,
        ),
        const SizedBox(height: 8),
        Text(t.prizeChance.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 2),
        SizedBox(
          width: 132,
          child: Column(
            children: [
              // The forecast the design leads with, because it is the number a
              // player can act on. Same model, same caveats.
              if (ifWin != null) ...[
                Text(
                  t.ifYouWin(percent: ifWin!.clamp(0, 100)),
                  textAlign: .center,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
                const SizedBox(height: 4),
              ],
              Text(
                t.prizeChanceNote,
                textAlign: .center,
                style: AppText.captionFaint,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.note,
    this.tone,
    this.chips = const [],
  });

  final String label;
  final String value;
  final String? note;
  final Color? tone;

  /// Points scored per finished game, newest last. Replaces [value] when set.
  final List<int> chips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(label.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        if (chips.isEmpty)
          Text(
            value,
            style: AppText.display.copyWith(
              fontSize: 24,
              color: tone ?? Palette.ink,
            ),
          )
        else
          // The last five, newest last — the same figures the viewer's own row
          // in the table carries, in the place the design asks for them.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: ScoreChips(scores: chips, visible: 5),
          ),
        if (note != null) ...[
          const SizedBox(height: 3),
          Text(note!, style: AppText.captionFaint),
        ],
      ],
    );
  }
}
