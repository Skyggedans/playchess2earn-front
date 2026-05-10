import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class PlayerTurnCard extends HookConsumerWidget {
  const PlayerTurnCard({
    super.key,
    required this.gameSide,
    required this.currentSide,
    required this.ownSide,
    required this.status,
  });

  final GameSide currentSide;
  final GameSide gameSide;
  final GameSide ownSide;
  final GameStatus status;

  String _getTextFromGameState(BuildContext context) {
    return gameSide == currentSide && gameSide == ownSide
        ? context.l10n.playerTimer_yourTurn
        : context.l10n.playerTimer_waitingForOpponent;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: 130,
      child: Card(
        color: gameSide == GameSide.black
            ? context.appColors.backgroundSwatch.shade900
            : context.appColors.backgroundSwatch.shade700,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child:
                status != GameStatus.waitingForOpponent &&
                    gameSide == currentSide &&
                    (gameSide == ownSide || gameSide == ownSide.opposite)
                ? Center(
                    child: Text(
                      _getTextFromGameState(context),
                      textAlign: TextAlign.center,
                      style: context.bodySmallTextStyle!.copyWith(
                        color: gameSide == currentSide && gameSide == ownSide
                            ? Colors.white
                            : context.colorSchemePrimary,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
