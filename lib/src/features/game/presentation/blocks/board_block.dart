import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/evaluation_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';

class BoardBlock extends HookConsumerWidget {
  const BoardBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(_gameId));

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) {
          final boardSize = constraints.maxWidth - 30;

          return SizedBox(
            width: constraints.maxWidth,
            height: boardSize,
            child: Row(
              crossAxisAlignment: .start,
              children: [
                EvaluationBar(
                  evaluation: gameState.evaluation,
                  height: boardSize,
                ),
                const SizedBox(width: 8),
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
              height: constraints.maxWidth - 30,
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  EvaluationBar(
                    evaluation: null,
                    height: constraints.maxWidth - 30,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: constraints.maxWidth - 30,
                    height: constraints.maxWidth - 30,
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
                        size: constraints.maxWidth - 30 - boardBorderWidth * 2,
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
                ],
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
}
