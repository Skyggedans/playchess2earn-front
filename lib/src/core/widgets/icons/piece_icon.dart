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
      .blackPawn => ('P.svg', blackColor),
      .blackRook => ('R.svg', blackColor),
      .blackKnight => ('N.svg', blackColor),
      .blackBishop => ('B.svg', blackColor),
      .blackQueen => ('Q.svg', blackColor),
      .blackKing => ('K.svg', blackColor),
      .whitePawn => ('P.svg', whiteColor),
      .whiteRook => ('R.svg', whiteColor),
      .whiteKnight => ('N.svg', whiteColor),
      .whiteBishop => ('B.svg', whiteColor),
      .whiteQueen => ('Q.svg', whiteColor),
      .whiteKing => ('K.svg', whiteColor),
    };

    return SizedBox(
      height: size,
      width: size,
      child: SvgPicture.asset(
        'assets/svg/${fileNameAndColor.$1}',
        colorFilter: ColorFilter.mode(fileNameAndColor.$2, .srcIn),
      ),
    );
  }
}
