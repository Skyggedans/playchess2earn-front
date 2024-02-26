import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/components/icons/icons.dart';
import 'package:playchess2earn/src/components/user/user.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class PlayerCard extends StatelessWidget {
  const PlayerCard({
    super.key,
    required this.gameState,
    required this.gameSide,
  });

  static const _maybeCapturedPieces = {
    GameSide.black: [
      Piece.whitePawn,
      Piece.whiteRook,
      Piece.whiteKnight,
      Piece.whiteBishop,
      Piece.whiteQueen,
      Piece.whiteKing,
    ],
    GameSide.white: [
      Piece.blackPawn,
      Piece.blackRook,
      Piece.blackKnight,
      Piece.blackBishop,
      Piece.blackQueen,
      Piece.blackKing,
    ]
  };

  static const _oppositePieces = {
    Piece.blackPawn: Piece.whitePawn,
    Piece.blackRook: Piece.whiteRook,
    Piece.blackKnight: Piece.whiteKnight,
    Piece.blackBishop: Piece.whiteBishop,
    Piece.blackQueen: Piece.whiteQueen,
    Piece.blackKing: Piece.whiteKing,
    Piece.whitePawn: Piece.blackPawn,
    Piece.whiteRook: Piece.blackRook,
    Piece.whiteKnight: Piece.blackKnight,
    Piece.whiteBishop: Piece.blackBishop,
    Piece.whiteQueen: Piece.blackQueen,
    Piece.whiteKing: Piece.blackKing,
  };

  final GameSide gameSide;
  final GameState gameState;

  User get player {
    final player = gameSide == GameSide.black
        ? gameState.lobbyGame?.blackPlayer
        : gameState.lobbyGame?.whitePlayer;

    assert(player != null, 'No $gameSide player in game state');

    return gameSide == GameSide.black
        ? gameState.lobbyGame!.blackPlayer!
        : gameState.lobbyGame!.whitePlayer!;
  }

  Widget _buildCapturedPieces(BuildContext context) {
    final children = _maybeCapturedPieces[gameSide]!
        .map(
          (piece) {
            final piecesOfType = _countCapturedPiecesOfType(piece);

            return List.filled(
              piecesOfType,
              piece == Piece.blackPawn || piece == Piece.whitePawn
                  ? SizedBox(
                      width: 6,
                      height: 16,
                      child: OverflowBox(
                        maxWidth: 16,
                        child: PieceIcon(
                          piece: piece,
                        ),
                      ),
                    )
                  : PieceIcon(
                      piece: piece,
                    ),
            );
          },
        )
        .toList()
        .flattened
        .toList();

    return SizedBox(
      height: 16,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }

  Widget _buildPlayerAvatarWithRating(BuildContext context) {
    return const SizedBox(
      width: 80,
      child: Stack(
        children: [
          Center(
            child: UserAvatar(),
          ),
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: UserRating(
                rating: 3000,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerSideAndNickname(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(
            color: gameSide == GameSide.black
                ? context.appColors.blackPieceColor
                : context.appColors.whitePieceColor,
            shape: BoxShape.circle,
          ),
        ),
        const Spacer6(),
        Text(
          player.nickname,
          style: context.bodySmallTextStyle!.copyWith(
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  int _countCapturedPiecesOfType(Piece piece) {
    final pieceCount = gameState.capturedPieces.get(piece) ?? 0;
    final oppositePieceCount =
        gameState.capturedPieces.get(_oppositePieces[piece]!) ?? 0;

    return pieceCount < oppositePieceCount
        ? 0
        : pieceCount - oppositePieceCount;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: Card(
        color: gameSide == GameSide.black
            ? context.appColors.backgroundSwatch.shade900
            : context.appColors.backgroundSwatch.shade700,
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildPlayerAvatarWithRating(context),
            const Spacer8(),
            _buildPlayerSideAndNickname(context),
            const Spacer8(),
            _buildCapturedPieces(context),
          ],
        ),
      ),
    );
  }
}
