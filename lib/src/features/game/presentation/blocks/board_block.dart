import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/pocket_block.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/analysis_board_position.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/drop_selection.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/board_moves.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/evaluation_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// Width reserved to the left of the board for the evaluation bar (bar + gap).
const double _evalBarReserve = analysisEvalBarReserve;

/// The evaluation bar / analysis board appear only once the game is finished —
/// during play they would leak engine hints to the players.
bool _isFinished(GameStatus? status) => status?.isFinished ?? false;

class BoardBlock extends ConsumerWidget {
  const BoardBlock({
    super.key,
    required this._gameId,
    this._isEvalBarUnder = false,
  });

  final String _gameId;

  /// Whether the finished game's evaluation bar runs under the board rather
  /// than beside it — a phone's, so the board is as wide as the players'
  /// strips around it (EG-806).
  final bool _isEvalBarUnder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(gameStateFeedProvider(_gameId)).value?.status;

    return _isFinished(status)
        ? _AnalysisBoard(gameId: _gameId, isEvalBarUnder: _isEvalBarUnder)
        : _LiveBoard(gameId: _gameId);
  }
}

/// The interactive board during play (and pre-game), driven by the live game
/// state.
class _LiveBoard extends ConsumerWidget {
  const _LiveBoard({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) => SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxWidth,
          child: RawBoard(
            gameState: gameState,
            isFlipped: ref.watch(boardFlippedProvider(gameId)),
            onMove: (from, to, uci, {promotion}) => ref
                .read(gameControllerProvider(gameId).notifier)
                .move(from, to, uci, promotion: promotion),
            onDrop: (role, square) => ref
                .read(gameControllerProvider(gameId).notifier)
                .drop(role, square),
            dropRole: ref.watch(dropSelectionProvider(gameId)),
            onDropRoleUsed: () =>
                ref.read(dropSelectionProvider(gameId).notifier).choose(null),
          ),
        ),
        orElse: () => _BoardFrame(
          size: constraints.maxWidth,
          fen: analysisStartFen,
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

/// The post-game board: a static position viewer driven by the selected round's
/// analysis at the current cursor ply, with the evaluation bar alongside. Pure
/// FEN rendering, so it works for any round without replaying moves.
class _AnalysisBoard extends ConsumerWidget {
  const _AnalysisBoard({required this.gameId, required this.isEvalBarUnder});

  final String gameId;
  final bool isEvalBarUnder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:fen, :move) = ref.watch(analysisBoardPositionProvider(gameId));

    // The side the viewer had in the round on the board, not in the current
    // one: every rematch swaps the colours (EG-501).
    final dc.Side own = ref.watch(analysisOwnSideProvider(gameId)) == .black
        ? .black
        : .white;

    final orientation = ref.watch(boardFlippedProvider(gameId))
        ? own.opposite
        : own;

    // An engine line opened from the analysis (EG-796) draws its move on the
    // board; before its first move, beside the one the game played instead.
    final line = ref.watch(analysisBoardLineProvider(gameId));

    final lastMove = line?.lastMove ?? boardMoveOf(uci: move?.uci);

    final shapes = {
      if (line?.played case final played?) _shapeOf(played, _playedArrow),
      if (line?.shown case final shown?) _shapeOf(shown, _bestArrow),
    };

    final evaluation = move == null
        ? null
        : PositionEvaluation(cp: move.cp, mate: move.mate);

    final isEngineShown = ref.watch(engineShownProvider(gameId));

    if (isEvalBarUnder) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final boardSize = constraints.maxWidth;

          return Column(
            mainAxisSize: .min,
            children: [
              _BoardFrame(
                size: boardSize,
                fen: fen,
                orientation: orientation,
                lastMove: lastMove,
                shapes: shapes,
              ),
              // Switched off means gone: the board keeps its size either way.
              if (isEngineShown) ...[
                const SizedBox(height: 6),
                EvaluationBar.horizontal(
                  evaluation: evaluation,
                  length: boardSize,
                ),
              ],
            ],
          );
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = constraints.maxWidth - _evalBarReserve;

        return SizedBox(
          width: constraints.maxWidth,
          height: boardSize,
          child: Row(
            crossAxisAlignment: .start,
            children: [
              // Switched off means gone, not greyed: the point of the switch
              // is to read the position without a number arguing with you.
              if (isEngineShown)
                EvaluationBar(evaluation: evaluation, height: boardSize)
              else
                const SizedBox(width: _evalBarReserve - 8),
              const SizedBox(width: 8),
              _BoardFrame(
                size: boardSize,
                fen: fen,
                orientation: orientation,
                lastMove: lastMove,
                shapes: shapes,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The yellow-framed board square — a static chessground position, optionally
/// overlaid with [child] (e.g. a loading spinner).
class _BoardFrame extends ConsumerWidget {
  const _BoardFrame({
    required this.size,
    required this.fen,
    this.orientation = dc.Side.white,
    this.lastMove,
    this.shapes = const {},
    this.child,
  });

  final double size;
  final String fen;
  final dc.Side orientation;
  final dc.Move? lastMove;
  final Set<cg.Shape> shapes;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);

    final innerRadius = BorderRadius.circular(
      boardCornerRadius - boardBorderWidth,
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border.all(
                color: Palette.yellow,
                width: boardBorderWidth,
              ),
              borderRadius: BorderRadius.circular(boardCornerRadius),
            ),
            child: ClipRRect(
              borderRadius: innerRadius,
              child: cg.StaticChessboard(
                size: size - boardBorderWidth * 2,
                orientation: orientation,
                fen: fen,
                lastMove: lastMove,
                shapes: shapes,
                settings: cg.StaticChessboardSettings(
                  borderRadius: innerRadius,
                  colorScheme: appearance.colorScheme,
                  pieceAssets: appearance.pieceAssets,
                ),
              ),
            ),
          ),
          if (child != null) Positioned.fill(child: child!),
        ],
      ),
    );
  }
}

/// The engine's move, drawn the way an analysis board draws a suggestion.
final _bestArrow = Palette.green.withValues(alpha: 0.85);

/// The move the game played instead of it: there, but in the background.
final _playedArrow = Palette.ink.withValues(alpha: 0.35);

/// A move as a shape on the board: an arrow from square to square, or — for a
/// crazyhouse drop, which comes from no square — a ring on the one it lands.
cg.Shape _shapeOf(dc.Move move, Color color) => switch (move) {
  dc.NormalMove(:final from, :final to) => cg.Arrow(
    color: color,
    orig: from,
    dest: to,
  ),
  dc.DropMove(:final to) => cg.Circle(color: color, orig: to),
};
