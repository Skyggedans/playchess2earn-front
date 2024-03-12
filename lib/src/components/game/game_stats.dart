import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/game/game.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/game.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class GameStats extends ConsumerWidget {
  const GameStats({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));
    final screenWidth = MediaQuery.of(context).size.width;

    return SizedBox(
      height: 100,
      child: gameStateAsync.maybeWhen(
        data: (gameState) {
          final gameTimeLimit = gameState.lobbyGame!.timeLimit;

          return Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (screenWidth >= 1100)
                Flexible(
                  flex: 1,
                  child: GameInfoCard(
                    game: gameState.lobbyGame!,
                  ),
                ),
              gameTimeLimit == GameTimeLimit.limited
                  ? PlayerTimeCard(
                      gameId: gameId,
                      gameSide: GameSide.white,
                    )
                  : PlayerTurnCard(
                      gameId: gameId,
                      gameSide: GameSide.white,
                    ),
              Stack(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlayerCard(
                        gameState: gameState,
                        gameSide: GameSide.white,
                      ),
                      PlayerCard(
                        gameState: gameState,
                        gameSide: GameSide.black,
                      ),
                    ],
                  ),
                  Positioned.fill(
                    child: Center(
                      child: GameRatingAndScore(
                        gameId: gameId,
                      ),
                    ),
                  ),
                ],
              ),
              gameTimeLimit == GameTimeLimit.limited
                  ? PlayerTimeCard(
                      gameId: gameId,
                      gameSide: GameSide.black,
                    )
                  : PlayerTurnCard(
                      gameId: gameId,
                      gameSide: GameSide.black,
                    ),
              if (screenWidth >= 1100)
                Flexible(
                  flex: 1,
                  child: GameStatsCard(
                    gameId: gameId,
                  ),
                ),
            ],
          );
        },
        orElse: () => const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }
}
