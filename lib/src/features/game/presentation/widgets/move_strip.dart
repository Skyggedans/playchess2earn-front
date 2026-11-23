import 'package:collection/collection.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/move_cell.dart';

/// The moves in one sideways row: numbered pairs, scrolled so the latest move
/// is the one you see without dragging. The phone's move bar and the tablet's
/// collapsed history both draw it.
class MoveStrip extends ConsumerWidget {
  const MoveStrip({
    super.key,
    required this._gameId,
    required this._history,
    required this._emptyText,
  });

  final String _gameId;
  final IList<Move> _history;

  /// What the strip says before the first move.
  final String _emptyText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_history.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Text(_emptyText, style: AppText.captionFaint),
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
              padding: const EdgeInsetsDirectional.only(end: 2),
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
