import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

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
///
/// The board also watches how it is used, for a paid move's telemetry
/// (EG-821): every press, move and release on it, whether a mouse hovered it,
/// and whether the move was dragged or tapped. It only listens — the board's
/// own gestures are untouched — and it reads nothing but the pointer.
class PuzzleBoard extends HookWidget {
  const PuzzleBoard({
    super.key,
    required this._fen,
    required this._onMove,
    this._hintSquare,
    this._isLocked = false,
    this._onPointerActivity,
    this._onHover,
  });

  final String _fen;

  /// The move, and how the board saw it made.
  final void Function(String uci, PuzzleInputKind inputKind) _onMove;

  /// The from-square the player asked for, highlighted on the board.
  final String? _hintSquare;

  /// True while a submit is in flight, so a second move cannot race the first.
  final bool _isLocked;

  /// A press, move or release of a pointer on the board.
  final VoidCallback? _onPointerActivity;

  /// A mouse moving over the board without a button down.
  final VoidCallback? _onHover;

  @override
  Widget build(BuildContext context) {
    final state = positionStateFromFen(_fen);

    // How the gesture in progress is being made. Settled on the way, not on
    // release: the board's own recogniser sees the release first and plays
    // the move before this listener hears of it.
    final inputKind = useRef(PuzzleInputKind.unknown);
    final pressedAt = useRef<Offset?>(null);

    return Stack(
      children: [
        MouseRegion(
          opaque: false,
          onHover: (_) => _onHover?.call(),
          child: Listener(
            onPointerDown: (event) {
              pressedAt.value = event.position;
              inputKind.value = .tap;
              _onPointerActivity?.call();
            },
            onPointerMove: (event) {
              final from = pressedAt.value;

              if (from != null &&
                  (event.position - from).distance > kTouchSlop) {
                inputKind.value = .drag;
              }

              _onPointerActivity?.call();
            },
            onPointerUp: (_) {
              pressedAt.value = null;
              _onPointerActivity?.call();
            },
            child: RawBoard(
              // Rebuild the controller when the position changes: a puzzle
              // board jumps between unrelated positions, which is not the
              // incremental update a live game makes.
              key: ValueKey(_fen),
              gameState: state,
              onMove: (from, to, uci, {promotion}) {
                if (_isLocked) return;

                _onMove(uci, inputKind.value);
              },
            ),
          ),
        ),
        if (_hintSquare case final hint?)
          Positioned.fill(
            child: IgnorePointer(
              // Inside the board's frame, where the squares start.
              child: Padding(
                padding: const EdgeInsets.all(boardBorderWidth),
                child: _HintSquare(square: hint, isBlackBelow: _isBlackToMove),
              ),
            ),
          ),
      ],
    );
  }

  /// The board is drawn from the side to move, which the fen's second field
  /// names.
  bool get _isBlackToMove => _fen.split(' ').elementAtOrNull(1) == 'b';
}

/// The hinted from-square, lit on the board itself (`solve.jsx:164`).
///
/// Placed by fraction of the board rather than by pixel: the board is a square
/// of eight equal files and ranks, so an eighth of it is one square at any
/// size, and nothing here has to know how chessground lays itself out.
class _HintSquare extends StatelessWidget {
  const _HintSquare({required this.square, required this.isBlackBelow});

  final String square;
  final bool isBlackBelow;

  @override
  Widget build(BuildContext context) {
    final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = int.tryParse(square.substring(1)) ?? 1;
    final column = isBlackBelow ? 7 - file : file;
    final row = isBlackBelow ? rank - 1 : 8 - rank;

    return Align(
      alignment: FractionalOffset(column / 7, row / 7),
      child: FractionallySizedBox(
        widthFactor: 1 / 8,
        heightFactor: 1 / 8,
        child: DecoratedBox(
          key: const ValueKey('puzzle-hint-square'),
          decoration: BoxDecoration(
            color: Palette.yellow.withValues(alpha: .28),
            border: Border.all(color: Palette.yellow, width: 2),
          ),
        ),
      ),
    );
  }
}
