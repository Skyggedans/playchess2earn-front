import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

class GameEndingText extends StatelessWidget {
  const GameEndingText({super.key, required this.gameState, this.style});

  final GameState gameState;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (gameState.status) {
      .aborted => context.t.game.gameAborted,
      .drawn when gameState.stalemate =>
        '${context.t.game.stalemate} • ${context.t.game.draw}',
      .drawn => context.t.game.draw,
      .finished when gameState.checkmate =>
        '${context.t.game.checkmate} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(gameState.winnerSide!.name))}',
      .finished when gameState.stalemate => context.t.game.stalemate,
      .resigned =>
        '${context.t.game.sideResigned(context: SideContext.values.byName(gameState.winnerSide!.opposite.name))} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(gameState.winnerSide!.name))}',
      .timedOut =>
        '${context.t.game.sideTimedOut(context: SideContext.values.byName(gameState.winnerSide!.opposite.name))} • ${context.t.game.sideIsVictorious(context: SideContext.values.byName(gameState.winnerSide!.name))}',
      _ => '',
    }, style: style);
  }
}
