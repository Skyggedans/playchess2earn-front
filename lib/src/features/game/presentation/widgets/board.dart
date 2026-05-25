import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';

class Board extends HookConsumerWidget {
  const Board({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) {
          return RawBoard(
            gameState: gameState,
            onMove: (from, to, uci, {promotion, isDrop}) => ref
                .read(gameControllerProvider(gameId).notifier)
                .move(from, to, uci, promotion: promotion, isDrop: isDrop),
          );
        },
        orElse: () => Stack(
          children: [
            cg.Chessboard.fixed(
              size: constraints.maxWidth,
              orientation: .white,
              fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR',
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
