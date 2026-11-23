import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';

/// The narrow-layout leaderboard entry: identity, then form, then the money,
/// then the follow + Challenge actions. [rank] is 1-based.
///
/// The design keeps "Total won" on this tier and drops it only on the narrowest
/// phones, along with the follow heart — which is the one place a row can give
/// up a column without losing what it is for.
class PlayerCard extends ConsumerWidget {
  const PlayerCard({
    super.key,
    required this.player,
    required this.rank,
    this.isCompact = false,
  });

  final Player player;
  final int rank;
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The design's narrowest tier drops the money cell and the follow heart
    // together (`players.css` at 560 window px, which reaches the layout here as
    // ~467 after the global scale).
    final hasMoney = MediaQuery.sizeOf(context).width >= Breakpoints.tinyPhone;

    // Same gesture as the table row, so the detail sheet is reachable on the
    // layout where the hover card never fires.
    return GestureDetector(
      onTap: () => ref.read(selectedPlayerProvider.notifier).toggle(player),
      behavior: .opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: isCompact ? 8 : 12,
        ),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Palette.line)),
        ),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            SizedBox(
              width: 26,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '$rank',
                  style: AppText.display.copyWith(
                    fontSize: 15,
                    color: Palette.inkDim,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  PlayerIdentityCell(player: player, isCompact: isCompact),
                  const SizedBox(height: 10),
                  FormCell(player: player, isCompact: isCompact),
                  if (hasMoney) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: .centerStart,
                      child: EarnedCell(
                        earned: player.earned,
                        avgStake: player.avgStake,
                        isCompact: isCompact,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  PlayerActions(player: player, showFollow: hasMoney),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
