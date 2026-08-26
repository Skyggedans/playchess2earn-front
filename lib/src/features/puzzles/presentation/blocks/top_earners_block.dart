import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';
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
          SizedBox(
            width: 26,
            child: Text(
              '${row.rank}',
              textAlign: .center,
              style: AppText.captionStrong.copyWith(
                color: isYou ? Palette.yellow : Palette.inkFaint,
              ),
            ),
          ),
          const SizedBox(width: 10),
          UserAvatar(avatarUrl: row.avatarUrl, size: 30),
          const SizedBox(width: 10),
          // `1fr auto auto` in the mockup, and on a phone the two auto columns
          // together are wider than the panel. Both give way under pressure,
          // the name later than the count, instead of the row running over.
          Expanded(
            flex: 3,
            child: Text(
              isYou ? t.you : row.nickname,
              style: isYou ? AppText.bodyBold : AppText.body,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          // The mockup's `1fr auto auto` does not fit a 390 frame — its own two
          // auto columns are wider than the panel there. The solve count is the
          // one cell carrying neither identity nor money, so it is what gives:
          // truncated to "8421 sol…" it says less than nothing.
          if (!isPhone) ...[
            const SizedBox(width: 8),
            Flexible(
              flex: 2,
              child: Text(
                t.solved(count: row.solved),
                style: AppText.caption.copyWith(fontSize: 12),
                maxLines: 1,
                overflow: .ellipsis,
                textAlign: .end,
              ),
            ),
          ],
          const SizedBox(width: 12),
          CoinAmount(
            amount: puzzleAmount(row.earned),
            size: 13,
            color: isYou ? Palette.yellow : Palette.green,
          ),
        ],
      ),
    );
  }
}
