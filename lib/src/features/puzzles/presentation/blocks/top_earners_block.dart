import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/signed_coin_amount.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// Who made the most from puzzles this week, with the viewer's own row pinned
/// below even when they are nowhere near the top.
class TopEarnersBlock extends StatelessWidget {
  const TopEarnersBlock({super.key, required this._leaderboard});

  final PuzzleLeaderboard _leaderboard;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.leaderboard;
    final you = _leaderboard.you;

    return SurfaceCard(
      padding: HubFrame.panelPadding(context),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          PanelHead(title: t.title, subtitle: t.subtitle),
          const SizedBox(height: 14),
          if (_leaderboard.top.isEmpty)
            EmptyState.line(t.empty)
          else
            for (final row in _leaderboard.top)
              _EarnerRow(key: ValueKey(row.nickname), row: row),
          if (you != null) ...[
            const SizedBox(height: 6),
            const Divider(height: 1, color: Palette.line),
            const SizedBox(height: 6),
            _EarnerRow(row: you, isYou: true),
          ],
        ],
      ),
    );
  }
}

class _EarnerRow extends StatelessWidget {
  const _EarnerRow({super.key, required this.row, this.isYou = false});

  final PuzzleLeaderboardRow row;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.leaderboard;
    final isPhone = HubFrame.isPhone(context);
    final solved = Text(
      t.solved(count: puzzleCount(row.solved)),
      style: AppText.caption.copyWith(fontSize: 12),
      maxLines: 1,
      overflow: .ellipsis,
      textAlign: isPhone ? .start : .end,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: isYou
          ? const BoxDecoration(
              color: Palette.yellowFill08,
              borderRadius: AppRadii.brSm,
            )
          : null,
      child: Row(
        children: [
          // The viewer's row is already highlighted as a whole; a medal on top
          // of that would be two accents on one line, so it keeps its digit.
          if (isYou)
            SizedBox(
              width: 26,
              child: Text(
                '${row.rank}',
                textAlign: .center,
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
            )
          else
            RankMedal(rank: row.rank),
          const SizedBox(width: 10),
          UserAvatar(avatarUrl: row.avatarUrl, size: 30),
          const SizedBox(width: 10),
          // `1fr auto auto` in the mockup. On the desktop frame the name and
          // the count share the line and both give way under pressure, the
          // name later than the count. The 390 frame has no room for a third
          // column at all, so there the count drops to a second line under the
          // name: it is the one number that says how the money was made, and
          // hiding it was the old answer.
          Expanded(
            flex: 3,
            child: isPhone
                ? Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      _EarnerName(row: row, isYou: isYou),
                      const SizedBox(height: 2),
                      solved,
                    ],
                  )
                : _EarnerName(row: row, isYou: isYou),
          ),
          if (!isPhone) ...[
            const SizedBox(width: 8),
            Flexible(flex: 2, child: solved),
          ],
          const SizedBox(width: 12),
          SignedCoinAmount(
            amount: row.earned,
            size: 13,
            color: isYou ? Palette.yellow : Palette.green,
          ),
        ],
      ),
    );
  }
}

/// The nickname with its title beside it, the way every other board draws a
/// player: the badge hugs the name, and it is the name that yields first.
class _EarnerName extends StatelessWidget {
  const _EarnerName({required this.row, required this.isYou});

  final PuzzleLeaderboardRow row;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.leaderboard;

    return Row(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: Text(
            isYou ? t.you : row.nickname,
            style: isYou ? AppText.bodyBold : AppText.body,
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        if (row.title != null) ...[
          const SizedBox(width: 6),
          TitleBadge(row.title!),
        ],
      ],
    );
  }
}
