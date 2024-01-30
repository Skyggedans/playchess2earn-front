import 'package:chessground/chessground.dart';
import 'package:dartchess/dartchess.dart'
    show algebraicLegalMoves, Position, Rule, Setup;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/game/game_stats.dart';
import 'package:playchess2earn/src/entities/entities.dart' hide Move;
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class GamePage extends HookConsumerWidget {
  const GamePage({
    super.key,
    required this.gameId,
  });

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authControllerProvider);
    final gameState = ref.watch(gameControllerProvider(gameId));
    final premove = useState<Move?>(null);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GameStats(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 500,
                width: 500,
                child: LayoutBuilder(builder: (context, constraints) {
                  if (!authUser.hasError &&
                      authUser.hasValue &&
                      authUser.value != null &&
                      !gameState.hasError &&
                      gameState.hasValue) {
                    final position =
                        _getPositionFromGameState(gameState.requireValue);

                    final meIsBlack =
                        gameState.requireValue.blackPlayerNickname ==
                            authUser.requireValue!.nickname;

                    final orientation = meIsBlack ? Side.black : Side.white;

                    final interactableSide = meIsBlack
                        ? InteractableSide.black
                        : InteractableSide.white;

                    final sideToMove = position.turn == dc.Side.white
                        ? Side.white
                        : Side.black;

                    final validMoves = algebraicLegalMoves(position);

                    return Board(
                      size: constraints.maxHeight,
                      data: BoardData(
                        fen: position.fen,
                        interactableSide: interactableSide,
                        isCheck: position.isCheck,
                        orientation: orientation,
                        premove: premove.value,
                        sideToMove: sideToMove,
                        validMoves: validMoves,
                      ),
                      onMove: (move, {isDrop, isPremove}) {
                        ref
                            .read(gameControllerProvider(gameId).notifier)
                            .move(move.from, move.to);
                      },
                      onPremove: (move) {
                        premove.value = move;
                      },
                    );
                  } else {
                    return Stack(
                      children: [
                        Board(
                          size: constraints.maxWidth,
                          data: const BoardData(
                            interactableSide: InteractableSide.none,
                            orientation: Side.white,
                            fen: '',
                          ),
                        ),
                        const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ],
                    );
                  }
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Position _getPositionFromGameState(GameState gameState) {
    final rule = _mapGameTypeToRule(gameState.lobby!.type);
    final setup = Setup.parseFen(gameState.fen!);

    return Position.setupPosition(rule, setup);
  }

  Rule _mapGameTypeToRule(GameType gameType) => switch (gameType) {
        GameType.classic => Rule.chess,
        GameType.antiChess => Rule.antichess,
        GameType.atomic => Rule.atomic,
        GameType.crazyHouse => Rule.crazyhouse,
        GameType.horde => Rule.horde,
        GameType.kingOfTheHill => Rule.kingofthehill,
        GameType.racingKings => Rule.racingKings,
        GameType.threeCheck => Rule.threecheck,
        _ => Rule.chess,
      };
}
