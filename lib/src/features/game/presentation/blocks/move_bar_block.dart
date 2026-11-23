import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_strip.dart';

/// `.mmb` — the phone's move history in a single scrolling row.
///
/// The board owns the phone's Game tab, and a full move list under it would
/// push the rest of the tab off the screen. The moves run sideways instead,
/// latest in view, with the draw/resign controls under them so a player never
/// has to leave the board to resign. The wider tiers keep the full
/// `HistoryBlock`.
class MoveBarBlock extends ConsumerWidget {
  const MoveBarBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateFeedProvider(_gameId));

    // Just for keeping it alive
    ref.watch(bishopNavigatorProvider(_gameId));

    return gameStateAsync.maybeWhen(
      data: (gameState) {
        final hasControls =
            (gameState.status?.isLive ?? false) && !gameState.isSpectator;

        // Before both are seated the bar says why the board is quiet, rather
        // than leaving the column without it.
        final isWaiting = gameState.status == .waitingForOpponent;

        return Container(
          clipBehavior: .antiAlias,
          decoration: BoxDecoration(
            color: Palette.navy2,
            border: Border.all(color: Palette.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
                child: MoveStrip(
                  gameId: _gameId,
                  history: gameState.history,
                  emptyText: isWaiting
                      ? context.t.game.gameHistory.noMovesYetWaiting
                      : context.t.game.gameHistory.noMovesYet,
                ),
              ),
              if (hasControls) ...[
                Container(height: 1, color: Palette.line),
                GameControls(gameId: _gameId, style: .menu),
              ],
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
