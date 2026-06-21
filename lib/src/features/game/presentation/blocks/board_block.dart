import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/evaluation_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';

/// Width reserved to the left of the board for the evaluation bar (bar + gap).
const double _evalBarReserve = 30;

/// The evaluation bar is post-game only — during play it would leak engine
/// hints to the players, so it appears solely once the game is finished.
bool _showsEvaluation(GameStatus? status) => const <GameStatus>[
  .aborted,
  .drawn,
  .finished,
  .givenUp,
  .resigned,
  .timedOut,
].contains(status);

class BoardBlock extends HookConsumerWidget {
  const BoardBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(_gameId));

    // Gate the bar on the game's terminal status (not the navigated history
    // state), so it stays visible — and the board keeps its size — while the
    // user steps through the analysis.
    final showsEval = _showsEvaluation(
      ref.watch(gameStateFeedProvider(_gameId)).value?.status,
    );

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) {
          final boardSize =
              constraints.maxWidth - (showsEval ? _evalBarReserve : 0);

          return SizedBox(
            width: constraints.maxWidth,
            height: boardSize,
            child: Row(
              crossAxisAlignment: .start,
              children: [
                if (showsEval) ...[
                  EvaluationBar(
                    evaluation: _evaluationFor(ref, gameState),
                    height: boardSize,
                  ),
                  const SizedBox(width: 8),
                ],
                SizedBox(
                  width: boardSize,
                  height: boardSize,
                  child: RawBoard(
                    gameState: gameState,
                    onMove: (from, to, uci, {promotion, isDrop}) => ref
                        .read(gameControllerProvider(_gameId).notifier)
                        .move(
                          from,
                          to,
                          uci,
                          promotion: promotion,
                          isDrop: isDrop,
                        ),
                  ),
                ),
              ],
            ),
          );
        },
        orElse: () => Stack(
          children: [
            SizedBox(
              width: constraints.maxWidth,
              height: constraints.maxWidth,
              child: Container(
                width: constraints.maxWidth,
                height: constraints.maxWidth,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Palette.yellow,
                    width: boardBorderWidth,
                  ),
                  borderRadius: BorderRadius.circular(boardCornerRadius),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    boardCornerRadius - boardBorderWidth,
                  ),
                  child: cg.Chessboard.fixed(
                    size: constraints.maxWidth - boardBorderWidth * 2,
                    settings: cg.ChessboardSettings(
                      borderRadius: BorderRadius.circular(
                        boardCornerRadius - boardBorderWidth,
                      ),
                    ),
                    orientation: .white,
                    fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR',
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      ),
    );
  }

  /// The White-point-of-view evaluation of the currently-viewed position, taken
  /// from the deeper post-game analysis so the bar matches the advantage graph
  /// and move list. Falls back to neutral while the analysis is still running or
  /// at the starting position.
  PositionEvaluation? _evaluationFor(WidgetRef ref, GameState gameState) {
    final analysis = ref.watch(gameAnalysisFeedProvider(_gameId)).value;
    final ply = gameState.lastMove?.number;

    if (analysis == null ||
        analysis.status != GameAnalysisStatus.ready ||
        ply == null ||
        ply < 1 ||
        ply > analysis.moves.length) {
      return null;
    }

    final move = analysis.moves[ply - 1];

    return PositionEvaluation(cp: move.cp, mate: move.mate);
  }
}
