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
///
/// Under the standings sits Finish early (`rail.jsx:122`): a player who stops
/// keeps the score they have and waits for the field, and the rail says so in
/// place of the button.
class StandingsRail extends StatelessWidget {
  const StandingsRail({
    super.key,
    required this._session,
    this._onFinishEarly,
    this._isBusy = false,
  });

  static const finishEarlyKey = ValueKey('puzzleFinishEarly');
  static const finishedKey = ValueKey('puzzleFinishedWaiting');

  final PuzzleSession _session;

  /// Asks to finish early; null where finishing is not offered.
  final VoidCallback? _onFinishEarly;

  final bool _isBusy;

  /// How many rows are paid when the server names no split — the depth of the
  /// split a server that predates EG-766 settles by.
  static const _fallbackPaidPlaces = 5;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails;
    final standings = _session.standings;
    final yourPlace = standings.indexWhere((p) => p.isYou) + 1;
    final split = _session.splitBps;
    final you = _session.you;
    final onFinishEarly = _onFinishEarly;
    final isFinished = you?.isFinished ?? false;
    final canFinish =
        you != null && onFinishEarly != null && _session.stake > 0;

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
        if (isFinished) ...[
          const SizedBox(height: 12),
          const _FinishedCard(key: finishedKey),
        ] else if (canFinish) ...[
          const SizedBox(height: 12),
          GhostButton(
            key: finishEarlyKey,
            expand: true,
            onPressed: _isBusy ? null : onFinishEarly,
            child: Text(t.tournament.finishEarly),
          ),
        ],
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
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    player.isYou ? t.duel.you : player.nickname,
                    style: player.isYou ? AppText.bodyBold : AppText.body,
                    overflow: .ellipsis,
                  ),
                ),
                if (player.title case final title?) ...[
                  const SizedBox(width: 6),
                  TitleBadge(title),
                ],
              ],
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

/// Where Finish early was, once it has been pressed: the run is over and the
/// field is still playing, so there is nothing to do but wait.
class _FinishedCard extends StatelessWidget {
  const _FinishedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.rails.tournament;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, size: 18, color: Palette.green),
              const SizedBox(width: 8),
              Expanded(child: Text(t.finished, style: AppText.bodyBold)),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.finishedHint, style: AppText.caption),
        ],
      ),
    );
  }
}
