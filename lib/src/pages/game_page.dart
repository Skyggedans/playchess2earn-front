import 'package:bishop/bishop.dart' as bishop;
import 'package:chessground/chessground.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/components/game/game_stats.dart';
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
    final game = useState<bishop.Game?>(null);
    final isSpectator = useState(true);
    final meIsBlack = useState<bool?>(null);
    final premove = useState<Move?>(null);

    if (!gameState.hasError && gameState.hasValue) {
      if (!authUser.hasError &&
          authUser.hasValue &&
          authUser.value != null &&
          [
            gameState.requireValue.blackPlayerNickname,
            gameState.requireValue.whitePlayerNickname
          ].contains(authUser.requireValue!.nickname)) {
        isSpectator.value = false;

        meIsBlack.value = gameState.requireValue.blackPlayerNickname ==
            authUser.requireValue!.nickname;
      }

      if (game.value == null) {
        game.value = bishop.Game(
            variant: _mapGameVariantToVariant(
                gameState.requireValue.lobbyGame!.variant),
            fen: gameState.requireValue.fen);
      } else if (game.value!.fen != gameState.requireValue.fen) {
        game.value!.loadFen(gameState.requireValue.fen!);
      }
    }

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
                  if (game.value != null) {
                    final interactableSide =
                        _getInteractableSide(meIsBlack.value);

                    final orientation = _getOrientation(meIsBlack.value);
                    final sideToMove = _getSideToMove(game.value!);
                    final validMoves = _getValidMoves(game.value!);

                    return Board(
                      size: constraints.maxHeight,
                      data: BoardData(
                        fen: game.value!.fen,
                        interactableSide: interactableSide,
                        isCheck: game.value!.inCheck,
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

  Side _getOrientation(bool? maybeIsBlack) =>
      maybeIsBlack ?? false ? Side.black : Side.white;

  InteractableSide _getInteractableSide(bool? maybeIsBlack) =>
      maybeIsBlack != null
          ? (maybeIsBlack ? InteractableSide.black : InteractableSide.white)
          : InteractableSide.none;

  Side _getSideToMove(bishop.Game game) =>
      game.turn == bishop.Bishop.white ? Side.white : Side.black;

  IMap<String, ISet<String>> _getValidMoves(bishop.Game game) {
    return game.algebraicMoves().fold(IMap(), (map, move) {
      final fromSquare = move.substring(0, 2);
      final toSquare = move.substring(2);

      return map
          .putIfAbsent(
            fromSquare,
            () => ISet(),
          )
          .map(
            (from, tos) => from == fromSquare
                ? MapEntry(from, tos.add(toSquare))
                : MapEntry(from, tos),
          );
    });
  }

  bishop.Variant _mapGameVariantToVariant(GameVariant gameVariant) =>
      switch (gameVariant) {
        GameVariant.classic => bishop.Variant.standard(),
        GameVariant.chess360 => bishop.Variant.chess960(),
        GameVariant.antiChess =>
          bishop.Variant.standard(), // TODO: make antichess
        GameVariant.atomic => bishop.Variant.atomic(),
        GameVariant.crazyHouse => bishop.Variant.crazyhouse(),
        GameVariant.horde => bishop.Variant.horde(),
        GameVariant.kingOfTheHill => bishop.Variant.kingOfTheHill(),
        GameVariant.racingKings =>
          bishop.Variant.standard(), // TODO: make racingKings
        GameVariant.threeCheck => bishop.Variant.threeCheck(),
        _ => bishop.Variant.standard(),
      };
}
