import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class GameEndingText extends StatelessWidget {
  const GameEndingText({super.key, required this._gameState, this._style});

  final GameState _gameState;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (_gameState.status) {
      .aborted => context.t.game.gameAborted,
      .drawn when _gameState.stalemate =>
        '${context.t.game.stalemate} • ${context.t.game.draw}',
      .drawn => context.t.game.draw,
      .finished when _gameState.checkmate =>
        '${context.t.game.checkmate} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(_gameState.winnerSide!.name))}',
      .finished when _gameState.stalemate => context.t.game.stalemate,
      .resigned =>
        '${context.t.game.sideResigned(context: SideContext.values.byName(_gameState.winnerSide!.opposite.name))} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(_gameState.winnerSide!.name))}',
      .timedOut =>
        '${context.t.game.sideTimedOut(context: SideContext.values.byName(_gameState.winnerSide!.opposite.name))} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(_gameState.winnerSide!.name))}',
      _ => '',
    }, style: _style);
  }
}
