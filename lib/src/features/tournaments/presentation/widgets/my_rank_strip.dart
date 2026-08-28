import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The viewer's own line, pinned above the field.
///
/// Before the first game there is a seed, not a rank — showing "#87" as though
/// it were a standing would present an ordering by rating as though it were a
/// result. Once play begins it becomes a real position, and what it is worth.
class MyRankStrip extends StatelessWidget {
  const MyRankStrip({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.standings.myRank;
    final me = _tournament.me;

    if (me == null) return const SizedBox.shrink();

    final isUpcoming = _tournament.status == .scheduled;
    final isOver = _tournament.status == .completed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Row(
        children: [
          Text(
            '#${me.seed ?? me.rank ?? '—'}',
            style: AppText.h3.copyWith(color: Palette.yellow),
          ),
          // How far you have moved since your last game finished. The server
          // stores the previous rank now, so this survives a reload — a client
          // that kept its own history would lose it on every refresh.
          if (me.rankDelta != null && me.rankDelta != 0) ...[
            const SizedBox(width: 6),
            _RankDelta(delta: me.rankDelta!),
          ],
          const SizedBox(width: 14),
          Expanded(
            child: Text(switch (true) {
              _ when isUpcoming => t.seeded(
                seed: me.seed ?? 0,
                field: _tournament.playerCount,
              ),
              _ when isOver && me.prize > 0 =>
                '${t.points(points: me.points)} · ${t.finalWon}',
              _ when isOver =>
                '${t.points(points: me.points)} · ${t.finalNothing}',
              _ => t.points(points: me.points),
            }, style: AppText.caption),
          ),
          if (me.prize > 0) ...[
            Text(t.onCourse, style: AppText.captionFaint),
            const SizedBox(width: 8),
            CoinAmount(amount: formatMoney(me.prize), size: 13),
          ],
        ],
      ),
    );
  }
}

/// `▲2` — places gained, or lost, since the viewer's last finished game.
///
/// The server stores the previous rank now, so this survives a reload; a client
/// keeping its own history would lose the comparison on every refresh.
class _RankDelta extends StatelessWidget {
  const _RankDelta({required this._delta});

  final int _delta;

  @override
  Widget build(BuildContext context) {
    final hasClimbed = _delta > 0;
    final color = hasClimbed ? Palette.green : Palette.redSoft;

    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          hasClimbed
              ? Icons.arrow_drop_up_rounded
              : Icons.arrow_drop_down_rounded,
          size: 18,
          color: color,
        ),
        Text(
          '${_delta.abs()}',
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ],
    );
  }
}

