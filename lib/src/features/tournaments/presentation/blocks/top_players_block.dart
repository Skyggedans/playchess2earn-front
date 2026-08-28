import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/rank_medal.dart';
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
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
            UserAvatar(avatarUrl: row.avatarUrl, size: 24),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                row.nickname,
                style: AppText.bodyBold,
                overflow: .ellipsis,
              ),
            ),
            // Already on the wire and never drawn until now.
            const SizedBox(width: 8),
            Pill(
              background: Palette.navy1,
              foreground: Palette.inkDim,
              child: Text('${row.rating}'),
            ),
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
