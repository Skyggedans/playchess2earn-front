import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/green_dot.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The people the viewer follows, and whether any of them is on a board here.
///
/// The follow heart in the standings had nowhere to lead: you could follow
/// someone and then had to find them again by hand in a field of hundreds.
/// This is the other half of that button.
class FollowingBlock extends ConsumerWidget {
  const FollowingBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.following;
    final following = ref.watch(followingListProvider).value;

    if (following == null) return const SizedBox.shrink();

    // Only the live grid can say who is playing; before the start and after the
    // end there is nothing to look up.
    final boardOf = _tournament.status.isLive
        ? ref.watch(tournamentBoardByUserProvider(_tournament.id))
        : const <int, TournamentBoard>{};

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Pill(child: Text('${following.length}')),
            ],
          ),
          const SizedBox(height: 12),
          if (following.isEmpty)
            EmptyState.line(t.empty)
          else
            ...following.map(
              (user) => _FollowRow(
                user: user,
                board: boardOf[user.userId]?.boardNumber,
                isOver: _tournament.status.isTerminal,
                onOpenBoard: boardOf[user.userId] == null
                    ? null
                    : () => GameRoute(boardOf[user.userId]!.gameId).go(context),
              ),
            ),
          if (following.isNotEmpty) ...[
            const SizedBox(height: 10),
            // Says where the follow actually goes. Without it the heart reads
            // as a bookmark rather than as something that will interrupt you.
            Text(t.pings, style: AppText.captionFaint),
          ],
        ],
      ),
    );
  }
}

class _FollowRow extends StatelessWidget {
  const _FollowRow({
    required this._user,
    required this._board,
    required this._isOver,
    required this._onOpenBoard,
  });

  final FollowedUser _user;

  /// The board they are on right now, when they are on one.
  final int? _board;
  final bool _isOver;
  final VoidCallback? _onOpenBoard;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.following;
    final board = _board;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          UserAvatar(
            avatarUrl: _user.avatarUrl,
            nickname: _user.nickname,
            size: 24,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ProfileLink(
              nickname: _user.nickname,
              child: Text(
                _user.nickname,
                style: AppText.captionStrong,
                overflow: .ellipsis,
              ),
            ),
          ),
          if (board != null)
            TextButton(
              onPressed: _onOpenBoard,
              child: Row(
                mainAxisSize: .min,
                children: [
                  const GreenDot(),
                  const SizedBox(width: 6),
                  Text(
                    t.playing(board: '$board'),
                    style: AppText.captionStrong.copyWith(color: Palette.green),
                  ),
                ],
              ),
            )
          else
            Text(_isOver ? t.over : t.idle, style: AppText.captionFaint),
        ],
      ),
    );
  }
}
