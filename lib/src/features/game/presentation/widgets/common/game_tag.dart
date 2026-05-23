import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/mid_dot.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_bet.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_times_short.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_variant_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

class GameTag extends StatelessWidget {
  const GameTag({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: context.theme.copyWith(
        iconTheme: context.theme.iconTheme.copyWith(color: Colors.grey),
      ),
      child: DefaultTextStyle(
        style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        child: Row(
          children: [
            GameVariantIcon(variant: game.variant),
            const Spacer6(),
            GameVariantText(variant: game.variant),
            if (game.timeLimit == .limited) ...[
              const Spacer6(),
              GameTimesShort(
                time: game.time,
                timeIncrement: game.timeIncrement,
              ),
            ],
            const Spacer6(),
            const MidDot(),
            const Spacer6(),
            GameBet(bet: game.bet),
          ],
        ),
      ),
    );
  }
}
