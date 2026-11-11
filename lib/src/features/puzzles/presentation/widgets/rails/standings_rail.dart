import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The live field for a race or a tournament.
///
/// One widget for both: they differ only in how many seats they have and how
/// many of them are paid, and both rank the same way the server settles — score
/// first, solves as the tie-break.
class StandingsRail extends StatelessWidget {
  const StandingsRail({super.key, required this._session});

  final PuzzleSession _session;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;
    final isRace = _session.mode == PuzzleMode.race;
    final standings = _session.standings;
    final yourPlace = standings.indexWhere((p) => p.isYou) + 1;
    final paidPlaces = isRace ? 3 : 5;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: PuzzleClock(
                  deadlineAt: _session.deadlineAt,
                  serverNow: _session.serverNow,
                ),
              ),
              if (yourPlace > 0)
                Pill(
                  child: Text(
                    t.tournament.place(
                      place: yourPlace,
                      field: standings.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Text(
                    isRace ? t.race.title : t.tournament.title,
                    style: AppText.bodyBold,
                  ),
                  const Spacer(),
                  Text('${t.tournament.prize} ', style: AppText.caption),
                  CoinAmount(
                    amount: puzzleAmount(_session.pot),
                    size: 13,
                    color: Palette.yellow,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final (index, player) in standings.indexed)
                _StandingRow(
                  key: ValueKey(player.nickname),
                  rank: index + 1,
                  player: player,
                  isPaid: index < paidPlaces,
                ),
              const SizedBox(height: 10),
              Text(
                isRace ? t.race.splits : '',
                style: AppText.caption.copyWith(color: Palette.inkFaint),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    super.key,
    required this.rank,
    required this.player,
    required this.isPaid,
  });

  final int rank;
  final PuzzlePlayer player;
  final bool isPaid;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            child: Text(
              '$rank',
              style: AppText.captionStrong.copyWith(
                color: isPaid ? Palette.yellow : Palette.inkFaint,
              ),
            ),
          ),
          UserAvatar(
            avatarUrl: player.avatarUrl,
            nickname: player.nickname,
            size: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              player.isYou ? t.duel.you : player.nickname,
              style: player.isYou ? AppText.bodyBold : AppText.body,
              overflow: .ellipsis,
            ),
          ),
          Text(t.race.points(count: player.score), style: AppText.caption),
        ],
      ),
    );
  }
}
