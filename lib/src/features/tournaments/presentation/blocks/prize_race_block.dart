import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/prize_race.dart';
import 'package:playchess2earn/src/features/tournaments/domain/tournament_live_merge.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// Who holds the places that pay, and who is one result away from one.
///
/// The standings have always held this, forty rows down a table. A spectator
/// wants it in one glance, and so does the player in fourth. Fed by the same
/// page and the same live frame as the table, so the two cannot disagree; a
/// seat that changes hands and a score that moves are animated, because a
/// number that silently becomes another number is how a race reads as a list.
class PrizeRaceBlock extends ConsumerWidget {
  const PrizeRaceBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.race;

    final page = ref
        .watch(tournamentStandingsProvider(_tournament.id, 0))
        .value;

    if (page == null) return const SizedBox.shrink();

    final live = ref
        .watch(tournamentLiveControllerProvider(_tournament.id))
        .value;

    final standings = live == null ? page : mergeStandingsLive(page, live);
    final places = _tournament.prize.places;

    final race = prizeRaceOf(
      standings.items,
      paidPlaces: places.isEmpty ? 0 : page.paidPlaces,
    );

    if (race == null) return const SizedBox.shrink();

    final lastPaid = race.lastPaid;

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: Palette.yellow,
              ),
              const SizedBox(width: 8),
              Text(
                (places.isEmpty ? t.titleFree : t.title).toUpperCase(),
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
              const Spacer(),
              if (places.isNotEmpty)
                Text(t.paid(count: race.places), style: AppText.captionFaint),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: .start,
            children: race.leaders.indexed
                .expand(
                  (entry) => [
                    if (entry.$1 > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _Seat(
                        place: entry.$1 + 1,
                        standing: entry.$2,
                        prize: entry.$1 < places.length
                            ? places[entry.$1].amount
                            : 0,
                      ),
                    ),
                  ],
                )
                .toList(),
          ),
          if (lastPaid != null || race.chasers.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Palette.line),
            const SizedBox(height: 10),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              crossAxisAlignment: .center,
              children: [
                if (lastPaid != null)
                  _Runner(
                    label: t.lastPaid,
                    standing: lastPaid,
                    note: t.points(points: lastPaid.points),
                    tone: Palette.yellow,
                  ),
                ...race.chasers.map(
                  (chaser) => _Runner(
                    label: t.chasing,
                    standing: chaser.standing,
                    note: chaser.pointsBehind == 0
                        ? t.level
                        : t.behind(points: chaser.pointsBehind),
                    tone: chaser.pointsBehind == 0
                        ? Palette.green
                        : Palette.inkDim,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One place on the podium and whoever is standing on it.
class _Seat extends StatelessWidget {
  const _Seat({
    required this.place,
    required this.standing,
    required this.prize,
  });

  final int place;
  final TournamentStanding standing;

  /// What the place pays; zero in a free arena.
  final double prize;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.race;
    final metal = RankMedal.metalFor(place) ?? Palette.inkDim;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: standing.isMe ? Palette.yellowFill08 : Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border(top: BorderSide(color: metal, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Text(
                formatPlace(context, place),
                style: AppText.captionStrong.copyWith(color: metal),
              ),
              const Spacer(),
              if (prize > 0) CoinAmount(amount: formatMoney(prize), size: 12),
            ],
          ),
          const SizedBox(height: 8),
          // Keyed by player: when the seat changes hands the newcomer fades
          // in over the one who lost it, instead of a name being swapped
          // under the reader's eye.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: .centerLeft,
              children: [...previous, ?current],
            ),
            child: ProfileLink(
              key: ValueKey(standing.userId),
              nickname: standing.nickname,
              child: Row(
                children: [
                  UserAvatar(
                    avatarUrl: standing.avatarUrl,
                    nickname: standing.nickname,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      standing.nickname,
                      style: AppText.bodyBold,
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                  ),
                  if (standing.isOnFire) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 15,
                      color: Palette.red,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          // The score counts up to its new value rather than jumping to it.
          TweenAnimationBuilder<double>(
            tween: Tween(end: standing.points.toDouble()),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              t.points(points: value.round()),
              style: AppText.captionStrong,
            ),
          ),
        ],
      ),
    );
  }
}

/// Somebody at or under the line, in one line.
class _Runner extends StatelessWidget {
  const _Runner({
    required this.label,
    required this.standing,
    required this.note,
    required this.tone,
  });

  final String label;
  final TournamentStanding standing;
  final String note;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return ProfileLink(
      nickname: standing.nickname,
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(
            '${label.toUpperCase()} · ${standing.rank}',
            style: AppText.captionFaint,
          ),
          const SizedBox(width: 8),
          UserAvatar(
            avatarUrl: standing.avatarUrl,
            nickname: standing.nickname,
            size: 20,
          ),
          const SizedBox(width: 6),
          Text(standing.nickname, style: AppText.captionStrong),
          const SizedBox(width: 8),
          Text(note, style: AppText.caption.copyWith(color: tone)),
        ],
      ),
    );
  }
}
