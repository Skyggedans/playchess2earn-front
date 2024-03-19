import 'package:flutter/material.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameTag extends StatelessWidget {
  const GameTag({
    super.key,
    required this.game,
  });

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GameVariantIcon(
          variant: game.variant,
          color: Colors.grey,
        ),
        const Spacer6(),
        GameVariantText(
          variant: game.variant,
        ),
        if (game.timeLimit == GameTimeLimit.limited) ...[
          const Spacer6(),
          GameTimesShort(
            time: game.time,
            timeIncrement: game.timeIncrement,
          ),
        ],
        const Spacer6(),
        const Icon(
          Icons.circle,
          size: 8,
          color: Colors.grey,
        ),
        const Spacer6(),
        GameBet(
          bet: game.bet,
        ),
      ],
    );
  }
}
