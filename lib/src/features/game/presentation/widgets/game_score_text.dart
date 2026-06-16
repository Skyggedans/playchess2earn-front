import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class GameScoreText extends StatelessWidget {
  const GameScoreText({super.key, required this._gameState, this._style});

  final GameState _gameState;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (_gameState.status) {
      .drawn => '½ - ½',
      .finished when _gameState.winnerSide == .white => '1 - 0',
      .finished when _gameState.winnerSide == .black => '0 - 1',
      _ => '',
    }, style: _style);
  }
}
