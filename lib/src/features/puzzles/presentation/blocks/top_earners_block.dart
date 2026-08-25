import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .end,
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Text(t.subtitle, style: AppText.caption),
            ],
          ),
          const SizedBox(height: 14),
          if (_leaderboard.top.isEmpty)
            EmptyState.line(t.empty)
          else
            for (final row in _leaderboard.top)
              _EarnerRow(key: ValueKey(row.nickname), row: row),
          if (you != null) ...[
            const SizedBox(height: 8),
            const Divider(height: 1, color: Palette.line),
            const SizedBox(height: 8),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${row.rank}',
              style: AppText.captionStrong.copyWith(
                color: isYou ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
          UserAvatar(avatarUrl: row.avatarUrl, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isYou ? t.you : row.nickname,
              style: isYou ? AppText.bodyBold : AppText.body,
              overflow: .ellipsis,
            ),
          ),
          Text(t.solved(count: row.solved), style: AppText.caption),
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
