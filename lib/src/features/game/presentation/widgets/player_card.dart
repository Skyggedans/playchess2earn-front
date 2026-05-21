import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/core/widgets/icons/piece_icon.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/user_avatar.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/user_rating.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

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
    ],
  };

  final GameSide gameSide;
  final GameState gameState;

  User? get player => gameSide == GameSide.black
      ? gameState.lobbyGame?.blackPlayer
      : gameState.lobbyGame?.whitePlayer;

  Widget _buildCapturedPieces(BuildContext context) {
    final children = _maybeCapturedPieces[gameSide]!
        .map((piece) {
          final piecesOfType = _countCapturedPiecesOfType(piece);

          return List.filled(
            piecesOfType,
            piece == Piece.blackPawn || piece == Piece.whitePawn
                ? SizedBox(
                    width: 6,
                    height: 16,
                    child: OverflowBox(
                      maxWidth: 16,
                      child: PieceIcon(piece: piece),
                    ),
                  )
                : PieceIcon(piece: piece),
          );
        })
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
    return SizedBox(
      width: 80,
      child: Stack(
        children: [
          const Center(child: UserAvatar()),
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: UserRating(rating: player!.rating ?? 1500),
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
          player!.nickname,
          style: context.bodySmallTextStyle!.copyWith(color: Colors.white),
        ),
      ],
    );
  }

  int _countCapturedPiecesOfType(Piece piece) {
    final pieceCount = gameState.capturedPieces.get(piece) ?? 0;
    final oppositePieceCount =
        gameState.capturedPieces.get(piece.opposite) ?? 0;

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
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: player == null
              ? const _WaitingForPlayer()
              : Column(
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
      ),
    );
  }
}

class _WaitingForPlayer extends StatelessWidget {
  const _WaitingForPlayer();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.max,
      children: [
        SizedBox.fromSize(
          size: const Size.square(25),
          child: const CircularProgressIndicator(),
        ),
        const Spacer8(),
        Text(
          context.l10n.playerTimer_waitingForOpponent,
          textAlign: TextAlign.center,
          style: context.bodySmallTextStyle,
        ),
      ],
    );
  }
}
