import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class Board extends HookConsumerWidget {
  const Board({
    super.key,
    required this.gameId,
  });

  final String gameId;

  cg.InteractableSide _getInteractableSide(GameState gameState) {
    if ([
      GameStatus.aborted,
      GameStatus.drawn,
      GameStatus.finished,
      GameStatus.givenUp,
      GameStatus.timedOut,
    ].contains(gameState.status)) {
      return cg.InteractableSide.none;
    }

    return switch (gameState.ownSide) {
      GameSide.black => cg.InteractableSide.black,
      GameSide.white => cg.InteractableSide.white,
      null => cg.InteractableSide.none,
    };
  }

  cg.Side _getOrientation(GameState gameState) => switch (gameState.ownSide) {
        GameSide.black => cg.Side.black,
        GameSide.white => cg.Side.white,
        null => cg.Side.white,
      };

  cg.Side? _getSideToMove(GameState gameState) =>
      switch (gameState.currentSide) {
        GameSide.black => cg.Side.black,
        GameSide.white => cg.Side.white,
        null => null,
      };

  cg.Move? _getLastMove(GameState gameState) => gameState.lastMove != null
      ? cg.Move(
          from: gameState.lastMove!.from!,
          to: gameState.lastMove!.to!,
        )
      : null;

  Piece? _getPieceFromRoleAndGameSide(cg.Move move, GameState gameState) =>
      gameState.ownSide == GameSide.black
          ? switch (move.promotion) {
              cg.Role.knight => Piece.blackKnight,
              cg.Role.queen => Piece.blackQueen,
              cg.Role.rook => Piece.blackRook,
              cg.Role.bishop => Piece.blackBishop,
              _ => null,
            }
          : switch (move.promotion) {
              cg.Role.knight => Piece.whiteKnight,
              cg.Role.queen => Piece.whiteQueen,
              cg.Role.rook => Piece.whiteRook,
              cg.Role.bishop => Piece.whiteBishop,
              _ => null,
            };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));
    final premove = useState<cg.Move?>(null);

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) {
          final interactableSide = _getInteractableSide(gameState);
          final orientation = _getOrientation(gameState);
          final sideToMove = _getSideToMove(gameState);
          final lastMove = _getLastMove(gameState);

          return cg.Board(
            size: constraints.biggest.shortestSide,
            data: cg.BoardData(
              lastMove: lastMove,
              fen: gameState.fen!,
              interactableSide: interactableSide,
              isCheck: gameState.inCheck ? true : null,
              orientation: orientation,
              premove: premove.value,
              sideToMove: sideToMove,
              validMoves: gameState.legalMoves,
            ),
            onMove: (move, {isDrop, isPremove}) =>
                ref.read(gameControllerProvider(gameId).notifier).move(
                      move.from,
                      move.to,
                      move.uci,
                      promotion: _getPieceFromRoleAndGameSide(move, gameState),
                    ),
            onPremove: (move) => premove.value = move,
          );
        },
        orElse: () => Stack(
          children: [
            cg.Board(
              size: constraints.maxWidth,
              data: const cg.BoardData(
                interactableSide: cg.InteractableSide.none,
                orientation: cg.Side.white,
                fen: '',
              ),
            ),
            const Positioned.fill(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
