import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameInfoCard extends StatelessWidget {
  const GameInfoCard({
    super.key,
    required this.game,
  });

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
            GameVariantIcon(
              gameVariant: game.variant,
              color: Colors.white,
            ),
            const Spacer8(),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_getGameVariantText(context, game.variant)} • ${_getGameTimes(context, game)}',
                    style: context.bodyMediumTextStyle!.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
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
                        Icon(MdiIcons.cameraOutline),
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
        GameVariant.chess360 => context.l10n.gameVariant_chess360,
        GameVariant.classic => context.l10n.gameVariant_classic,
        GameVariant.crazyHouse => context.l10n.gameVariant_crazyHouse,
        GameVariant.horde => context.l10n.gameVariant_horde,
        GameVariant.kingOfTheHill => context.l10n.gameVariant_kingOfTheHill,
        GameVariant.racingKings => context.l10n.gameVariant_racingKings,
        GameVariant.threeCheck => context.l10n.gameVariant_threeCheck,
      };

  String _getGameTimes(BuildContext context, Game game) {
    final time =
        context.l10n.minutes(formatDurationInFractionalMins(game.time));
    final timeIncrement = context.l10n.seconds(game.timeIncrement.inSeconds);

    return '$time+$timeIncrement';
  }
}
