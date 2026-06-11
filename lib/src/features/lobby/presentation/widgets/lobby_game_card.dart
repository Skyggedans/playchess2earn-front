import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';

/// `@media (max-width:860px)` reflow — rank | player | action on top, a packed
/// meta row (mode · awaiting · stake) below. Fair-play & video are dropped.
class LobbyGameCard extends StatelessWidget {
  const LobbyGameCard({
    super.key,
    required this.game,
    required this.rank,
    required this.onJoin,
  });

  final LobbyRow game;
  final int rank;
  final ValueChanged<String> onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 13, 16, 13),
      decoration: BoxDecoration(
        color: game.mine ? Palette.yellowFill08 : Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        border: Border(
          left: game.mine
              ? const BorderSide(color: Palette.yellow, width: 3)
              : BorderSide.none,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '$rank',
                  style: AppText.display.copyWith(
                    fontSize: 16,
                    color: game.mine ? Palette.yellow : Palette.inkDim,
                  ),
                ),
              ),
              PlayerAvatar(name: game.name, online: game.online, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        game.name,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Pill(child: Text('${game.rating}')),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              game.mine
                  ? const SizedBox.shrink()
                  : JoinButton(onTap: () => onJoin(game.id)),
            ],
          ),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ModeCell(mode: game.mode, tc: game.tc),
                WaitCell(wait: game.wait),
                CoinAmount(
                  amount: game.stake,
                  size: 13,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
