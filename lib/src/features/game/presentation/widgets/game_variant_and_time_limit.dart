import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_times_short.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_time_limit_icon.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';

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
        mainAxisSize: .min,
        children: [
          GameVariantIcon(variant: game.variant, size: 14, color: Colors.white),
          const Spacer6(),
          GameTimeLimitIcon(timeLimit: game.timeLimit),
          if (game.timeLimit == .limited)
            GameTimesShort(time: game.time, timeIncrement: game.timeIncrement),
        ],
      ),
    );
  }
}
