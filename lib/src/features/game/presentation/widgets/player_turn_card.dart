import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';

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
        ? context.t.game.playerTimer.yourTurn
        : context.t.game.playerTimer.waitingForOpponent;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(gameId));

    return SizedBox(
      width: 130,
      child: Card(
        color: gameSide == .black
            ? context.appColors.backgroundSwatch.shade900
            : context.appColors.backgroundSwatch.shade700,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: gameStateAsync.maybeWhen(
              data: (gameState) {
                return gameState.status != .waitingForOpponent &&
                        !gameState.isSpectator &&
                        gameState.ownSide != null &&
                        gameSide == gameState.currentSide
                    ? Center(
                        child: Text(
                          _getTextFromGameState(context, gameState),
                          textAlign: .center,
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
