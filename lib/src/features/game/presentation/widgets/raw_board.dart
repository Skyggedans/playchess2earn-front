import 'dart:math';

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Outer radius of the board frame. The board is inset by [boardBorderWidth]
/// on every side so it still fits exactly within its allotted square.
const double boardBorderWidth = 2.0;
const double boardCornerRadius = 14.0;

class RawBoard extends HookConsumerWidget {
  const RawBoard({
    super.key,
    required this._gameState,
    this._isPreview = false,
    this._onMove,
  });

  final GameState _gameState;
  final bool _isPreview;

  final void Function(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    bool? isDrop,
  })?
  _onMove;

  cg.PlayerSide _getPlayerSide(GameState gameState) {
    if (const <GameStatus>[
      .aborted,
      .drawn,
      .finished,
      .resigned,
      .timedOut,
      .waitingForOpponent,
    ].contains(gameState.status)) {
      return .none;
    }

    return switch (gameState.ownSide) {
      .black => .black,
      .white => .white,
      null => .none,
    };
  }

  dc.Side _getOrientation(GameState gameState) => switch (gameState.ownSide) {
    .black => .black,
    .white => .white,
    null => .white,
  };

  dc.Side _getSideToMove(GameState gameState) =>
      switch (gameState.currentSide) {
        .black => .black,
        .white => .white,
        null => .white,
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
        .white =>
          move.from.rank == dc.Rank.seventh && move.to.rank == dc.Rank.eighth,
        .black =>
          move.from.rank == dc.Rank.second && move.to.rank == dc.Rank.first,
      };

  Piece? _getPromotionPiece(dc.Role role, GameState gameState) =>
      gameState.ownSide == .black
      ? switch (role) {
          .knight => .blackKnight,
          .queen => .blackQueen,
          .rook => .blackRook,
          .bishop => .blackBishop,
          _ => null,
        }
      : switch (role) {
          .knight => .whiteKnight,
          .queen => .whiteQueen,
          .rook => .whiteRook,
          .bishop => .whiteBishop,
          _ => null,
        };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premove = useState<dc.NormalMove?>(null);
    final promotionMove = useState<dc.NormalMove?>(null);

    return LayoutBuilder(
      builder: (context, constraints) {
        final playerSide = _getPlayerSide(_gameState);
        final orientation = _getOrientation(_gameState);
        final sideToMove = _getSideToMove(_gameState);
        final lastMove = _getLastMove(_gameState);
        final validMoves = _getValidMoves(_gameState);
        final size = min(constraints.maxHeight, constraints.maxWidth);

        final innerRadius = BorderRadius.circular(
          boardCornerRadius - boardBorderWidth,
        );

        return Stack(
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
                child: cg.Chessboard(
                  size: size - boardBorderWidth * 2,
                  settings: cg.ChessboardSettings(
                    enableCoordinates: !_isPreview,
                    borderRadius: innerRadius,
                  ),
                  orientation: orientation,
                  fen: _gameState.fen!,
                  lastMove: lastMove,
                  game: cg.GameData(
                    playerSide: playerSide,
                    sideToMove: sideToMove,
                    validMoves: validMoves,
                    promotionMove: promotionMove.value,
                    isCheck: _gameState.inCheck ? true : null,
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
                        _onMove?.call(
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
                      _onMove?.call(
                        pending.from.name,
                        pending.to.name,
                        fullMove.uci,
                        promotion: _getPromotionPiece(role, _gameState),
                      );
                    },
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: Text(
                _gameState.id ?? '',
                style: context.textTheme.labelSmall,
              ),
            ),
          ],
        );
      },
    );
  }
}
