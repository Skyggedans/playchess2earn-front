import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/drop_selection.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// The edge of the board a hand sits at.
enum BoardEdge { top, bottom }

/// The width the post-game board keeps free on its left for the evaluation
/// bar; a hand under it lines up with the board, not with the bar.
const analysisEvalBarReserve = 30.0;

/// A crazyhouse hand at one [edge] of the board: that of the side whose pieces
/// start at that edge — the board's orientation, a flip included. Nothing at
/// all on any other variant.
///
/// During the game it holds what the board shows: the live position, or one
/// stepped back to in the move list. The player's own hand on the live
/// position is the one pieces are dragged or tapped from. Once the game is
/// over it follows the analysis board.
class BoardPocket extends ConsumerWidget {
  const BoardPocket({super.key, required this._gameId, required this._edge});

  final String _gameId;
  final BoardEdge _edge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (live == null || live.lobbyGame?.variant != .crazyHouse) {
      return const SizedBox.shrink();
    }

    final isFinished = live.status?.isFinished ?? false;

    // Once the game is over, the side the viewer had in the round on the
    // analysis board: every rematch swaps the colours (EG-501).
    final ownSide = isFinished
        ? ref.watch(analysisOwnSideProvider(_gameId))
        : live.ownSide;

    final dc.Side own = ownSide == .black ? .black : .white;
    final isFlipped = ref.watch(boardFlippedProvider(_gameId));
    final bottom = isFlipped ? own.opposite : own;
    final side = _edge == .bottom ? bottom : bottom.opposite;
    final pieceAssets = ref.watch(boardAppearanceProvider).pieceAssets;

    if (isFinished) {
      final fen = ref.watch(analysisBoardPositionProvider(_gameId)).fen;

      return _PocketRow(
        inset: analysisEvalBarReserve,
        builder: (squareSize) => PocketBar(
          side: side,
          pockets: pocketsOfFen(fen) ?? const IMapConst({}),
          pieceAssets: pieceAssets,
          squareSize: squareSize,
        ),
      );
    }

    final shown = ref.watch(gameStateSwitcherProvider(_gameId)).value ?? live;
    final isHistory = shown.lastMove?.number != live.lastMove?.number;

    final isOwnHand =
        !live.isSpectator &&
        live.ownSide != null &&
        side == own &&
        !isHistory &&
        (live.status?.isLive ?? false);

    final selected = ref.watch(dropSelectionProvider(_gameId));
    final selection = ref.read(dropSelectionProvider(_gameId).notifier);

    return _PocketRow(
      builder: (squareSize) => PocketBar(
        side: side,
        pockets: shown.pockets,
        pieceAssets: pieceAssets,
        squareSize: squareSize,
        selected: isOwnHand ? selected : null,
        onSelect: isOwnHand ? selection.choose : null,
      ),
    );
  }
}

/// A hand's row, as wide as the board beside it: its slots are sized from the
/// board's squares.
class _PocketRow extends StatelessWidget {
  const _PocketRow({required this.builder, this.inset = 0});

  final Widget Function(double squareSize) builder;
  final double inset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Padding(
        padding: EdgeInsets.only(left: inset, top: 4, bottom: 4),
        child: Align(
          alignment: .centerLeft,
          child: builder((constraints.maxWidth - inset) / 8),
        ),
      ),
    );
  }
}
