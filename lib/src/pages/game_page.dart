import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/game/game.dart';

class GamePage extends HookConsumerWidget {
  const GamePage({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                child: Board(
                  gameId: gameId,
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
