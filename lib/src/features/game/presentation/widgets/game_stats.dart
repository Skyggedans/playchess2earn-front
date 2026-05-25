import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_info_card.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_rating_and_score.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_stats_card.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/player_card.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/player_time_card.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/player_turn_card.dart';

class GameStats extends ConsumerWidget {
  const GameStats({super.key, required this.gameId});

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
            mainAxisSize: .max,
            mainAxisAlignment: .center,
            crossAxisAlignment: .stretch,
            children: [
              if (screenWidth >= 1100)
                Flexible(
                  flex: 1,
                  child: GameInfoCard(game: gameState.lobbyGame!),
                ),
              gameTimeLimit == .limited
                  ? PlayerTimeCard(gameId: gameId, gameSide: .white)
                  : PlayerTurnCard(gameId: gameId, gameSide: .white),
              Stack(
                children: [
                  Row(
                    mainAxisSize: .min,
                    children: [
                      PlayerCard(gameState: gameState, gameSide: .white),
                      PlayerCard(gameState: gameState, gameSide: .black),
                    ],
                  ),
                  Positioned.fill(
                    child: Center(child: GameRatingAndScore(gameId: gameId)),
                  ),
                ],
              ),
              gameTimeLimit == .limited
                  ? PlayerTimeCard(gameId: gameId, gameSide: .black)
                  : PlayerTurnCard(gameId: gameId, gameSide: .black),
              if (screenWidth >= 1100)
                Flexible(flex: 1, child: GameStatsCard(gameId: gameId)),
            ],
          );
        },
        orElse: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
