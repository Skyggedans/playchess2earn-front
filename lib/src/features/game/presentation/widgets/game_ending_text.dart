import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class GameEndingText extends StatelessWidget {
  const GameEndingText({super.key, required this.gameState, this.style});

  final GameState gameState;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(switch (gameState.status) {
      .aborted => context.l10n.gameAborted,
      .drawn when gameState.stalemate =>
        '${context.l10n.stalemate} • ${context.l10n.draw}',
      .drawn => context.l10n.draw,
      .finished when gameState.checkmate =>
        '${context.l10n.checkmate} • ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}',
      .finished when gameState.stalemate => context.l10n.stalemate,
      .resigned =>
        '${context.l10n.sideResigned(gameState.winnerSide!.opposite.name)} • ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}',
      .timedOut =>
        '${context.l10n.sideTimedOut(gameState.winnerSide!.opposite.name)} • ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}',
      _ => '',
    }, style: style);
  }
}
