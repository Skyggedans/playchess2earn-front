import 'dart:math' as math;

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// The smallest square a preview's hand is sized from, so its slots stay
/// legible beside a thumbnail whose own squares are a few pixels wide.
const _minSquareSize = 17.5;

/// A board preview with its crazyhouse hands: the hand of the side at the top
/// of [board] above it, the other's below, read from [fen] and only shown. In
/// crazyhouse the pieces in hand are half of the position — a preview without
/// them shows a side a piece or two down.
///
/// The hands are sized from the board's squares, and on a thumbnail as large
/// as five slots across its width allow. A FEN with no hands — any other
/// variant's — or no FEN at all gives [board] alone.
class BoardWithHands extends ConsumerWidget {
  const BoardWithHands({
    super.key,
    required this._fen,
    required this._board,
    this._bottom = .white,
  });

  final String? _fen;
  final Widget _board;

  /// The side whose pieces start at the bottom of the board.
  final GameSide _bottom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fen = _fen;
    final pockets = fen == null ? null : pocketsOfFen(fen);

    if (pockets == null) return _board;

    final pieceAssets = ref.watch(boardAppearanceProvider).pieceAssets;
    final dc.Side bottom = _bottom == .black ? .black : .white;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final squareSize = math.min(
          math.max(width / 8, _minSquareSize),
          width / (pocketRoles.length * pocketSlotScale),
        );

        return Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            _PreviewHand(
              side: bottom.opposite,
              pockets: pockets,
              pieceAssets: pieceAssets,
              squareSize: squareSize,
            ),
            _board,
            _PreviewHand(
              side: bottom,
              pockets: pockets,
              pieceAssets: pieceAssets,
              squareSize: squareSize,
            ),
          ],
        );
      },
    );
  }
}

/// One side's hand beside a preview, lined up with the board's left edge.
class _PreviewHand extends StatelessWidget {
  const _PreviewHand({
    required this._side,
    required this._pockets,
    required this._pieceAssets,
    required this._squareSize,
  });

  final dc.Side _side;
  final IMap<Piece, int> _pockets;
  final cg.PieceAssets _pieceAssets;
  final double _squareSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Align(
        alignment: .centerLeft,
        child: PocketBar(
          side: _side,
          pockets: _pockets,
          pieceAssets: _pieceAssets,
          squareSize: _squareSize,
        ),
      ),
    );
  }
}
