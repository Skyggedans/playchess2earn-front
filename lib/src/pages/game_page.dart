import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/components/game/game.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class GamePage extends StatelessWidget {
  const GamePage({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GameStats(
            gameId: gameId,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 500,
                width: 500,
                child: Stack(
                  children: [
                    Board(
                      gameId: gameId,
                    ),
                    _BoardPopUps(
                      gameId: gameId,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 400,
                child: GameHistoryCard(
                  gameId: gameId,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoardPopUps extends ConsumerWidget {
  const _BoardPopUps({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) => switch (gameState.status) {
        GameStatus.drawn => Container(
            decoration: const BoxDecoration(
              color: Color.fromRGBO(0, 0, 0, 0.3),
            ),
            child: const Center(
              child: Text('drawn'),
            ),
          ),
        _ => const SizedBox.shrink(),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
