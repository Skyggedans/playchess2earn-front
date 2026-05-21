import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/core/widgets/game/game_variant_text.dart';
import 'package:playchess2earn/src/core/widgets/icons/game_variant_icon.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GameVariantIcon(variant: game.variant, color: Colors.white),
            const Spacer8(),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameVariantText(variant: game.variant),
                  const Spacer6(),
                  Text(
                    context.l10n.gameStats_playingNow,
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Icon(Icons.screen_share_outlined),
                        const Icon(Icons.mic_outlined),
                        Icon(Icons.camera_alt_outlined),
                      ],
                    ),
                    const Spacer6(),
                    Text(
                      context.l10n.gameStats_requirements,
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
        GameVariant.antiChess => context.l10n.gameVariant_antiChess,
        GameVariant.atomic => context.l10n.gameVariant_atomic,
        GameVariant.chess960 => context.l10n.gameVariant_chess960,
        GameVariant.classic => context.l10n.gameVariant_classic,
        GameVariant.crazyHouse => context.l10n.gameVariant_crazyHouse,
        GameVariant.horde => context.l10n.gameVariant_horde,
        GameVariant.kingOfTheHill => context.l10n.gameVariant_kingOfTheHill,
        GameVariant.racingKings => context.l10n.gameVariant_racingKings,
        GameVariant.threeCheck => context.l10n.gameVariant_threeCheck,
      };

  String _getGameTimes(BuildContext context, Game game) {
    final time = context.l10n.minutes(
      formatDurationInFractionalMins(game.time),
    );
    final timeIncrement = context.l10n.seconds(game.timeIncrement.inSeconds);

    return '$time+$timeIncrement';
  }
}
