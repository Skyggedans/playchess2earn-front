import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';

/// The solving board for one position.
///
/// The position is whatever the server last said it is: a correct move comes
/// back with the authoritative fen (the solver's move and the scripted reply
/// already applied), and a rejected one comes back with nothing, so this
/// re-renders the fen it already had and the piece snaps home. Nothing about the
/// outcome is decided here.
///
/// Legal moves are computed locally only so the board knows what to offer —
/// the server validates independently and always wins.
class PuzzleBoard extends StatelessWidget {
  const PuzzleBoard({
    super.key,
    required this._fen,
    required this._onMove,
    this._hintSquare,
    this._isLocked = false,
  });

  final String _fen;
  final ValueChanged<String> _onMove;

  /// The from-square the player asked for, highlighted on the board.
  final String? _hintSquare;

  /// True while a submit is in flight, so a second move cannot race the first.
  final bool _isLocked;

  @override
  Widget build(BuildContext context) {
    final state = positionStateFromFen(_fen);

    return Stack(
      children: [
        RawBoard(
          // Rebuild the controller when the position changes: a puzzle board
          // jumps between unrelated positions, which is not the incremental
          // update a live game makes.
          key: ValueKey(_fen),
          gameState: state,
          onMove: (from, to, uci, {promotion, isDrop}) {
            if (_isLocked) return;

            _onMove(uci);
          },
        ),
        if (_hintSquare != null)
          Positioned.fill(child: IgnorePointer(child: _HintGlow())),
      ],
    );
  }
}

/// A soft wash over the board while a hint is showing.
///
/// Deliberately not a square marker: chessground owns square geometry, and a
/// hand-computed overlay would drift from it on every board size. The from-square
/// is spoken instead, in the footer text next to the hint button.
class _HintGlow extends StatelessWidget {
  const _HintGlow();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(boardCornerRadius),
        border: Border.all(color: Palette.yellow, width: 2),
      ),
    );
  }
}
