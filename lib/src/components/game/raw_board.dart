import 'dart:math';

import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class RawBoard extends HookConsumerWidget {
  const RawBoard({
    super.key,
    required this.gameState,
    this.isPreview = false,
    this.onMove,
  });

  final GameState gameState;
  final bool isPreview;
  final void Function(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    bool? isDrop,
  })? onMove;

  cg.InteractableSide _getInteractableSide(GameState gameState) {
    if ([
      GameStatus.aborted,
      GameStatus.drawn,
      GameStatus.finished,
      GameStatus.givenUp,
      GameStatus.timedOut,
      GameStatus.waitingForOpponent,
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
    final premove = useState<cg.Move?>(null);

    return LayoutBuilder(builder: (context, constraints) {
      final interactableSide = _getInteractableSide(gameState);
      final orientation = _getOrientation(gameState);
      final sideToMove = _getSideToMove(gameState);
      final lastMove = _getLastMove(gameState);

      return Stack(
        children: [
          cg.Board(
            size: min(constraints.maxHeight, constraints.maxWidth),
            settings: cg.BoardSettings(
              enableCoordinates: !isPreview,
            ),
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
            onMove: (move, {isDrop, isPremove}) => onMove?.call(
              move.from,
              move.to,
              move.uci,
              promotion: _getPieceFromRoleAndGameSide(move, gameState),
              isDrop: isDrop,
            ),
            onPremove: (move) => premove.value = move,
          ),
          Positioned(
            top: 0,
            left: 0,
            child: Text(
              gameState.id ?? '',
              style: context.textTheme.labelSmall,
            ),
          ),
        ],
      );
    });
  }
}
