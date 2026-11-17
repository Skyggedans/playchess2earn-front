import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_clock.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The live field for a tournament, ranked the way the server settles — score
/// first, solves as the tie-break. A race draws its field as lanes instead, in
/// `RaceRail`.
class StandingsRail extends StatelessWidget {
  const StandingsRail({super.key, required this._session});

  final PuzzleSession _session;

  /// How many rows are paid when the server names no split — the depth of the
  /// split a server that predates EG-766 settles by.
  static const _fallbackPaidPlaces = 5;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;
    final standings = _session.standings;
    final yourPlace = standings.indexWhere((p) => p.isYou) + 1;
    final split = _session.splitBps;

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
                  Text(t.tournament.title, style: AppText.bodyBold),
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
                  isPaid: split == null
                      ? index < _fallbackPaidPlaces
                      : _shareAt(split, index) != null,
                  share: split == null ? null : _shareAt(split, index),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// The place's cut in basis points, or null past the split — and for a
  /// zero share, which settlement pays nothing on either.
  int? _shareAt(List<int> split, int index) {
    final share = split.elementAtOrNull(index);

    return share != null && share > 0 ? share : null;
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({
    super.key,
    required this.rank,
    required this.player,
    required this.isPaid,
    this.share,
  });

  final int rank;
  final PuzzlePlayer player;
  final bool isPaid;

  /// This place's cut of the pot in basis points, the mockup's gold `40%`;
  /// null outside the paid zone or when the server named no split.
  final int? share;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;
    final share = this.share;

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
          if (share != null) ...[
            Text(
              puzzleShare(share),
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            t.tournament.points(count: player.score),
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
