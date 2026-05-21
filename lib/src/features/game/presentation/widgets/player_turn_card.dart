import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class PlayerTurnCard extends HookConsumerWidget {
  const PlayerTurnCard({
    super.key,
    required this.gameId,
    required this.gameSide,
  });

  final String gameId;
  final GameSide gameSide;

  String _getTextFromGameState(BuildContext context, GameState gameState) {
    return gameSide == gameState.currentSide && gameSide == gameState.ownSide
        ? context.l10n.playerTimer_yourTurn
        : context.l10n.playerTimer_waitingForOpponent;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return SizedBox(
      width: 130,
      child: Card(
        color: gameSide == GameSide.black
            ? context.appColors.backgroundSwatch.shade900
            : context.appColors.backgroundSwatch.shade700,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: gameStateAsync.maybeWhen(
              data: (gameState) {
                return gameState.status != GameStatus.waitingForOpponent &&
                        gameSide == gameState.currentSide &&
                        (gameSide == gameState.ownSide ||
                            gameSide == gameState.ownSide!.opposite)
                    ? Center(
                        child: Text(
                          _getTextFromGameState(context, gameState),
                          textAlign: TextAlign.center,
                          style: context.bodySmallTextStyle!.copyWith(
                            color:
                                gameSide == gameState.currentSide &&
                                    gameSide == gameState.ownSide
                                ? Colors.white
                                : context.colorSchemePrimary,
                          ),
                        ),
                      )
                    : const SizedBox.shrink();
              },
              orElse: () => const CircularProgressIndicator(),
            ),
          ),
        ),
      ),
    );
  }
}
