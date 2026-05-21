import 'dart:math';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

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
  })?
  onMove;

  cg.PlayerSide _getPlayerSide(GameState gameState) {
    if ([
      GameStatus.aborted,
      GameStatus.drawn,
      GameStatus.finished,
      GameStatus.givenUp,
      GameStatus.timedOut,
      GameStatus.waitingForOpponent,
    ].contains(gameState.status)) {
      return cg.PlayerSide.none;
    }

    return switch (gameState.ownSide) {
      GameSide.black => cg.PlayerSide.black,
      GameSide.white => cg.PlayerSide.white,
      null => cg.PlayerSide.none,
    };
  }

  dc.Side _getOrientation(GameState gameState) => switch (gameState.ownSide) {
    GameSide.black => dc.Side.black,
    GameSide.white => dc.Side.white,
    null => dc.Side.white,
  };

  dc.Side _getSideToMove(GameState gameState) =>
      switch (gameState.currentSide) {
        GameSide.black => dc.Side.black,
        GameSide.white => dc.Side.white,
        null => dc.Side.white,
      };

  dc.NormalMove? _getLastMove(GameState gameState) =>
      gameState.lastMove != null &&
          gameState.lastMove!.from != null &&
          gameState.lastMove!.to != null
      ? dc.NormalMove(
          from: dc.Square.fromName(gameState.lastMove!.from!),
          to: dc.Square.fromName(gameState.lastMove!.to!),
        )
      : null;

  cg.ValidMoves _getValidMoves(GameState gameState) => gameState.legalMoves.map(
    (from, tos) => MapEntry(
      dc.Square.fromName(from),
      tos.map(dc.Square.fromName).toISet(),
    ),
  );

  bool _isPromotionMove(dc.NormalMove move, dc.Side sideToMove) =>
      switch (sideToMove) {
        dc.Side.white =>
          move.from.rank == dc.Rank.seventh && move.to.rank == dc.Rank.eighth,
        dc.Side.black =>
          move.from.rank == dc.Rank.second && move.to.rank == dc.Rank.first,
      };

  Piece? _getPromotionPiece(dc.Role role, GameState gameState) =>
      gameState.ownSide == GameSide.black
      ? switch (role) {
          dc.Role.knight => Piece.blackKnight,
          dc.Role.queen => Piece.blackQueen,
          dc.Role.rook => Piece.blackRook,
          dc.Role.bishop => Piece.blackBishop,
          _ => null,
        }
      : switch (role) {
          dc.Role.knight => Piece.whiteKnight,
          dc.Role.queen => Piece.whiteQueen,
          dc.Role.rook => Piece.whiteRook,
          dc.Role.bishop => Piece.whiteBishop,
          _ => null,
        };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premove = useState<dc.NormalMove?>(null);
    final promotionMove = useState<dc.NormalMove?>(null);

    return LayoutBuilder(
      builder: (context, constraints) {
        final playerSide = _getPlayerSide(gameState);
        final orientation = _getOrientation(gameState);
        final sideToMove = _getSideToMove(gameState);
        final lastMove = _getLastMove(gameState);
        final validMoves = _getValidMoves(gameState);

        return Stack(
          children: [
            cg.Chessboard(
              size: min(constraints.maxHeight, constraints.maxWidth),
              settings: cg.ChessboardSettings(enableCoordinates: !isPreview),
              orientation: orientation,
              fen: gameState.fen!,
              lastMove: lastMove,
              game: cg.GameData(
                playerSide: playerSide,
                sideToMove: sideToMove,
                validMoves: validMoves,
                promotionMove: promotionMove.value,
                isCheck: gameState.inCheck ? true : null,
                premovable: (
                  premove: premove.value,
                  onSetPremove: (move) =>
                      premove.value = move as dc.NormalMove?,
                ),
                onMove: (move, {viaDragAndDrop}) {
                  if (move is! dc.NormalMove) return;
                  if (_isPromotionMove(move, sideToMove)) {
                    promotionMove.value = move;
                  } else {
                    onMove?.call(
                      move.from.name,
                      move.to.name,
                      move.uci,
                      isDrop: viaDragAndDrop,
                    );
                  }
                },
                onPromotionSelection: (role) {
                  final pending = promotionMove.value;
                  promotionMove.value = null;
                  if (pending == null || role == null) return;
                  final fullMove = pending.withPromotion(role);
                  onMove?.call(
                    pending.from.name,
                    pending.to.name,
                    fullMove.uci,
                    promotion: _getPromotionPiece(role, gameState),
                  );
                },
              ),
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
      },
    );
  }
}
