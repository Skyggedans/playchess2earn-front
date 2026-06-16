import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_bet.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_times_short.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_variant_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';

class GameTag extends StatelessWidget {
  const GameTag({super.key, required this._game});

  final Game _game;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: context.theme.copyWith(
        iconTheme: context.theme.iconTheme.copyWith(color: Colors.grey),
      ),
      child: DefaultTextStyle(
        style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
        child: Row(
          spacing: 6,
          children: [
            GameVariantIcon(variant: _game.variant),
            GameVariantText(variant: _game.variant),
            if (_game.timeLimit == .limited)
              GameTimesShort(
                time: _game.time,
                timeIncrement: _game.timeIncrement,
              ),
            const MidDot(),
            GameBet(bet: _game.bet),
          ],
        ),
      ),
    );
  }
}
