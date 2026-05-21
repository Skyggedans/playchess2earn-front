import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

class PieceIcon extends StatelessWidget {
  PieceIcon({
    super.key,
    required this.piece,
    this.size = 16,
    Color? blackColor,
    Color? whiteColor,
  }) : blackColor = blackColor ?? Colors.grey.shade700,
       whiteColor = whiteColor ?? Colors.white;

  final Piece piece;
  final double? size;
  final Color blackColor;
  final Color whiteColor;

  @override
  Widget build(BuildContext context) {
    final fileNameAndColor = switch (piece) {
      Piece.blackPawn => ('P.svg', blackColor),
      Piece.blackRook => ('R.svg', blackColor),
      Piece.blackKnight => ('N.svg', blackColor),
      Piece.blackBishop => ('B.svg', blackColor),
      Piece.blackQueen => ('Q.svg', blackColor),
      Piece.blackKing => ('K.svg', blackColor),
      Piece.whitePawn => ('P.svg', whiteColor),
      Piece.whiteRook => ('R.svg', whiteColor),
      Piece.whiteKnight => ('N.svg', whiteColor),
      Piece.whiteBishop => ('B.svg', whiteColor),
      Piece.whiteQueen => ('Q.svg', whiteColor),
      Piece.whiteKing => ('K.svg', whiteColor),
    };

    return SizedBox(
      height: size,
      width: size,
      child: SvgPicture.asset(
        'assets/svg/${fileNameAndColor.$1}',
        colorFilter: ColorFilter.mode(fileNameAndColor.$2, BlendMode.srcIn),
      ),
    );
  }
}
