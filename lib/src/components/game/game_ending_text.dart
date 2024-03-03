import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class GameEndingText extends StatelessWidget {
  const GameEndingText({
    super.key,
    required this.gameState,
    this.style,
  });

  final GameState gameState;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Text(
      switch (gameState.status) {
        GameStatus.aborted => context.l10n.gameAborted,
        GameStatus.drawn when gameState.stalemate =>
          '${context.l10n.stalemate} • ${context.l10n.draw}',
        GameStatus.drawn => context.l10n.draw,
        GameStatus.finished when gameState.checkmate =>
          '''${context.l10n.checkmate} • 
        ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}''',
        GameStatus.finished when gameState.stalemate => context.l10n.stalemate,
        GameStatus.resigned =>
          '''${context.l10n.sideResigned(gameState.winnerSide!.opposite.name)} • 
        ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}''',
        GameStatus.timedOut =>
          '''${context.l10n.sideTimedOut(gameState.winnerSide!.opposite.name)} • 
        ${context.l10n.sideIsVictorious(gameState.winnerSide!.name)}''',
        _ => '',
      },
      style: style,
    );
  }
}
