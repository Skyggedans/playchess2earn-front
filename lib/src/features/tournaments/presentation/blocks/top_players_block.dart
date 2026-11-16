import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// Who is winning the schedule.
///
/// Ranked on arena points rather than prize money, so a free tournament counts
/// for the same as a paid one — this is a board about playing, and ranking it
/// by spending would say something the product does not mean.
class TopPlayersBlock extends HookConsumerWidget {
  const TopPlayersBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.leaderboard;
    final speed = useState<GameSpeedClass?>(null);
    final leaders = ref.watch(tournamentLeaderboardProvider(speed.value)).value;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              // Ten rows are a teaser; the mockup's "›" is the way to the
              // whole ranking.
              IconButton(
                tooltip: t.fullRanking,
                onPressed: () => const PlayersRoute().go(context),
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: Palette.inkDim,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppFilterChip(
                label: t.all,
                selected: speed.value == null,
                onTap: () => speed.value = null,
              ),
              ...GameSpeedClass.values.map(
                (it) => AppFilterChip(
                  label: it.label(context),
                  selected: speed.value == it,
                  onTap: () => speed.value = it,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (leaders == null)
            const SkeletonRows(rowCount: 4, rowHeight: 44)
          else if (leaders.isEmpty)
            EmptyState.line(
              t.empty,
              padding: const EdgeInsets.symmetric(vertical: 28),
            )
          else
            ...leaders.map((row) => _LeaderRow(row: row)),
        ],
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.row});

  final TournamentLeaderRow row;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.leaderboard;

    return ProfileLink(
      nickname: row.nickname,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            RankMedal(rank: row.rank),
            UserAvatar(
              avatarUrl: row.avatarUrl,
              nickname: row.nickname,
              size: 24,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                row.nickname,
                style: AppText.bodyBold,
                overflow: .ellipsis,
              ),
            ),
            // Copied from a proven lichess or chess.com link, so it rests on
            // the same evidence as the rating standing next to it.
            if (row.title != null) ...[
              const SizedBox(width: 6),
              TitleBadge(row.title!),
            ],
            // Already on the wire and never drawn until now.
            const SizedBox(width: 8),
            Pill(
              background: Palette.navy1,
              foreground: Palette.inkDim,
              child: Text('${row.rating}'),
            ),
            // Only with a speed selected: across every category at once the
            // rating is a summary, and a month's movement of a summary would
            // not answer "since when, in what".
            if (row.ratingDelta != null) ...[
              const SizedBox(width: 6),
              _RatingDelta(delta: row.ratingDelta!),
            ],
            const Spacer(),
            Text(
              t.tournaments(count: row.tournaments),
              style: AppText.captionFaint,
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 56,
              child: Text(
                t.points(points: row.points),
                textAlign: .end,
                style: AppText.captionStrong,
              ),
            ),
            if (row.earned > 0) ...[
              const SizedBox(width: 12),
              CoinAmount(amount: formatMoney(row.earned), size: 12),
            ],
          ],
        ),
      ),
    );
  }
}

/// `t10-delta` — how far the rating has moved over the last month.
class _RatingDelta extends StatelessWidget {
  const _RatingDelta({required this._delta});

  final int _delta;

  @override
  Widget build(BuildContext context) {
    final hasRisen = _delta > 0;

    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          hasRisen
              ? Icons.arrow_drop_up_rounded
              : Icons.arrow_drop_down_rounded,
          size: 16,
          color: hasRisen ? Palette.green : Palette.redSoft,
        ),
        Text(
          '${_delta.abs()}',
          style: AppText.badge.copyWith(
            color: hasRisen ? Palette.green : Palette.redSoft,
          ),
        ),
      ],
    );
  }
}
