import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/core/widgets/game/game_times_short.dart';
import 'package:playchess2earn/src/core/widgets/icons/game_time_limit_icon.dart';
import 'package:playchess2earn/src/core/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';

class GameVariantAndTimeLimit extends StatelessWidget {
  const GameVariantAndTimeLimit({
    // ignore: unused_element
    super.key,
    required this.game,
  });

  final Game game;

  @override
  Widget build(BuildContext context) {
    return IconTheme(
      data: context.iconTheme.copyWith(color: Colors.white),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameVariantIcon(variant: game.variant, size: 14, color: Colors.white),
          const Spacer6(),
          GameTimeLimitIcon(timeLimit: game.timeLimit),
          if (game.timeLimit == GameTimeLimit.limited)
            GameTimesShort(time: game.time, timeIncrement: game.timeIncrement),
        ],
      ),
    );
  }
}
