import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';

/// The narrow-layout leaderboard entry: identity, then form, then the follow +
/// Challenge actions. [rank] is 1-based.
class PlayerCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Container(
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
                const SizedBox(height: 12),
                PlayerActions(player: player),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
