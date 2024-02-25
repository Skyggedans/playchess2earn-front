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
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));
    final screenWidth = MediaQuery.of(context).size.width;

    return SizedBox(
      height: 100,
      child: switch (gameStateAsync) {
        AsyncData(value: final gameState) => Row(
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
              PlayerTimeCard(
                gameId: gameId,
                gameSide: GameSide.black,
              ),
              Stack(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PlayerCard(
                        gameState: gameState,
                        gameSide: GameSide.black,
                      ),
                      PlayerCard(
                        gameState: gameState,
                        gameSide: GameSide.white,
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
              PlayerTimeCard(
                gameId: gameId,
                gameSide: GameSide.white,
              ),
              if (screenWidth >= 1100)
                Flexible(
                  flex: 1,
                  child: GameStatsCard(
                    gameId: gameId,
                  ),
                ),
            ],
          ),
        _ => const Center(
            child: CircularProgressIndicator(),
          ),
      },
    );
  }
}
