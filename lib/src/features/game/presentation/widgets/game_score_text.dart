import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class GameScoreText extends StatelessWidget {
  const GameScoreText({super.key, required this.gameState, this.style});

  final GameState gameState;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (gameState.status) {
      .drawn => '½ - ½',
      .finished when gameState.winnerSide == .white => '1 - 0',
      .finished when gameState.winnerSide == .black => '0 - 1',
      _ => '',
    }, style: style);
  }
}
