import 'package:collection/collection.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_cell.dart';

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
                padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                child: _MoveStrip(gameId: _gameId, history: gameState.history),
              ),
              if (hasControls) ...[
                Container(height: 1, color: Palette.line),
                GameControls(gameId: _gameId),
              ],
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// The moves themselves: numbered pairs laid out sideways, scrolled so the
/// latest move is the one you see without dragging.
class _MoveStrip extends ConsumerWidget {
  const _MoveStrip({required this._gameId, required this._history});

  final String _gameId;
  final IList<Move> _history;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_history.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Text(
          context.t.game.gameHistory.noMovesYet,
          style: AppText.captionFaint,
        ),
      );
    }

    final currentNumber = ref
        .watch(gameHistoryControllerProvider(_gameId))
        .value
        ?.lastMove
        ?.number;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      reverse: true,
      child: Row(
        children: [
          for (final (index, pair) in _history.slices(2).indexed) ...[
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Text(
                '${index + 1}.',
                style: AppText.statusLabel.copyWith(fontSize: 12.5),
              ),
            ),
            for (final move in pair)
              MoveCell(
                gameId: _gameId,
                move: move,
                isSelected: currentNumber == move.number,
              ),
          ],
        ],
      ),
    );
  }
}
