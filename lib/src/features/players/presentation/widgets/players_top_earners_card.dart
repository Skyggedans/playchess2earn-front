import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// Who is up the most this week.
///
/// The rail can come back with fewer than six rows, or none: the board keeps
/// only players actually in profit, so a quiet week is a short rail rather than
/// six empty slots pretending otherwise.
class PlayersTopEarnersCard extends ConsumerWidget {
  const PlayersTopEarnersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rail = context.t.players.rail;
    final earners = ref.watch(playersTopEarnersProvider);

    return SurfaceCard(
      color: Palette.navy2,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 8),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.emoji_events_outlined,
                size: 17,
                color: Palette.yellow,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(rail.earnersTitle, style: AppText.h3)),
              Text(
                '${rail.earnersPeriod} ›',
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
            ],
          ),
          const SizedBox(height: 13),
          switch (earners) {
            AsyncData(:final value) when value.rows.isEmpty => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: EmptyState.line(
                rail.earnersEmpty,
                padding: EdgeInsets.zero,
              ),
            ),
            AsyncData(:final value) => Column(
              mainAxisSize: .min,
              children: value.rows.map((row) => _EarnerRow(row: row)).toList(),
            ),
            AsyncError() => Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: EmptyState.line(
                context.t.players.board.loadError,
                padding: EdgeInsets.zero,
              ),
            ),
            _ => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          },
        ],
      ),
    );
  }
}

class _EarnerRow extends StatelessWidget {
  const _EarnerRow({required this.row});

  final PlayerEarnerRow row;

  @override
  Widget build(BuildContext context) {
    final rail = context.t.players.rail;
    final isUp = row.delta >= 0;
    final title = row.title;
    final country = row.country;

    return InkWell(
      onTap: () => openUserProfile(context, row.nickname),
      borderRadius: AppRadii.brSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              child: Text(
                '${row.rank}',
                textAlign: .center,
                style: AppText.display.copyWith(
                  fontSize: 15,
                  // Only the leader's rank is gold (design `.te-row.top1`).
                  color: row.rank == 1 ? Palette.yellow : Palette.inkFaint,
                ),
              ),
            ),
            const SizedBox(width: 11),
            UserAvatar(
              avatarUrl: row.avatarUrl,
              nickname: row.nickname,
              size: 32,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          row.nickname,
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: AppText.bodyBold.copyWith(fontSize: 13.5),
                        ),
                      ),
                      if (title != null && title.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        TitleBadge(title),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rail.earnersSub(
                      cc: country ?? unknownStat,
                      winPct: row.winPercent,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: AppText.captionFaint.copyWith(color: Palette.inkDim),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: .end,
              mainAxisSize: .min,
              children: [
                CoinAmount(
                  amount: formatCoinAmountGrouped(row.earned),
                  size: 12,
                  color: Palette.yellow,
                  style: AppText.bodyBold.copyWith(
                    fontSize: 14,
                    color: Palette.yellow,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '${isUp ? '▲' : '▼'} ${formatCoinAmountGrouped(row.delta.abs())}',
                  style: AppText.captionStrong.copyWith(
                    fontSize: 11,
                    color: isUp ? Palette.green : Palette.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
