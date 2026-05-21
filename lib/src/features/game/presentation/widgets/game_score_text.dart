import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

class GameScoreText extends StatelessWidget {
  const GameScoreText({super.key, required this.gameState, this.style});

  final GameState gameState;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (gameState.status) {
      GameStatus.drawn => '½ - ½',
      GameStatus.finished when gameState.winnerSide == GameSide.white =>
        '1 - 0',
      GameStatus.finished when gameState.winnerSide == GameSide.black =>
        '0 - 1',
      _ => '',
    }, style: style);
  }
}
