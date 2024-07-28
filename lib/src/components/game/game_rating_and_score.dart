import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameRatingAndScore extends ConsumerWidget {
  const GameRatingAndScore({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: context.backgroundColor,
              shape: BoxShape.circle,
            ),
            child: Align(
              child: GameRatingIcon(
                rating: gameState.lobbyGame!.rating,
                color: context.colorSchemePrimary,
                size: 26,
              ),
            ),
          ),
          Container(
            height: 20,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: ShapeDecoration(
              color: context.backgroundColor,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  gameState.whitePlayerScore.toString(),
                  style: context.bodyMediumTextStyle!.copyWith(
                    color: context.appColors.okColor,
                  ),
                ),
                const Text(' - '),
                Text(
                  gameState.blackPlayerScore.toString(),
                  style: context.bodyMediumTextStyle!.copyWith(
                    color: context.appColors.okColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      orElse: () => const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
