import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/common/game_variant_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/icons/game_variant_icon.dart';

class GameInfoCard extends StatelessWidget {
  const GameInfoCard({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.appColors.backgroundSwatch.shade600,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: .center,
          children: [
            GameVariantIcon(variant: game.variant, color: Colors.white),
            const Spacer8(),
            Expanded(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .start,
                children: [
                  GameVariantText(variant: game.variant),
                  const Spacer6(),
                  Text(
                    context.t.game.gameStats.playingNow,
                    style: context.bodySmallTextStyle!.copyWith(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            if (game.recordable)
              IntrinsicWidth(
                child: Column(
                  mainAxisAlignment: .center,
                  children: [
                    Row(
                      mainAxisSize: .max,
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        const Icon(Icons.screen_share_outlined),
                        const Icon(Icons.mic_outlined),
                        Icon(Icons.camera_alt_outlined),
                      ],
                    ),
                    const Spacer6(),
                    Text(
                      context.t.game.gameStats.requirements,
                      style: context.bodySmallTextStyle!.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getGameVariantText(BuildContext context, GameVariant gameVariant) =>
      switch (gameVariant) {
        .antiChess => context.t.game.gameVariant.antiChess,
        .atomic => context.t.game.gameVariant.atomic,
        .chess960 => context.t.game.gameVariant.chess960,
        .classic => context.t.game.gameVariant.classic,
        .crazyHouse => context.t.game.gameVariant.crazyHouse,
        .horde => context.t.game.gameVariant.horde,
        .kingOfTheHill => context.t.game.gameVariant.kingOfTheHill,
        .racingKings => context.t.game.gameVariant.racingKings,
        .threeCheck => context.t.game.gameVariant.threeCheck,
      };

  String _getGameTimes(BuildContext context, Game game) {
    final time = context.t.common.minutes(
      count: formatDurationInFractionalMins(game.time),
    );
    final timeIncrement = context.t.common.seconds(
      count: game.timeIncrement.inSeconds,
    );

    return '$time+$timeIncrement';
  }
}
