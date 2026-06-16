import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';

class PieceIcon extends StatelessWidget {
  PieceIcon({
    super.key,
    required this._piece,
    this._size = 16,
    Color? blackColor,
    Color? whiteColor,
  }) : _blackColor = blackColor ?? Colors.grey.shade700,
       _whiteColor = whiteColor ?? Colors.white;

  final Piece _piece;
  final double? _size;
  final Color _blackColor;
  final Color _whiteColor;

  @override
  Widget build(BuildContext context) {
    final fileNameAndColor = switch (_piece) {
      .blackPawn => ('P.svg', _blackColor),
      .blackRook => ('R.svg', _blackColor),
      .blackKnight => ('N.svg', _blackColor),
      .blackBishop => ('B.svg', _blackColor),
      .blackQueen => ('Q.svg', _blackColor),
      .blackKing => ('K.svg', _blackColor),
      .whitePawn => ('P.svg', _whiteColor),
      .whiteRook => ('R.svg', _whiteColor),
      .whiteKnight => ('N.svg', _whiteColor),
      .whiteBishop => ('B.svg', _whiteColor),
      .whiteQueen => ('Q.svg', _whiteColor),
      .whiteKing => ('K.svg', _whiteColor),
    };

    return SizedBox(
      height: _size,
      width: _size,
      child: SvgPicture.asset(
        'assets/svg/${fileNameAndColor.$1}',
        colorFilter: ColorFilter.mode(fileNameAndColor.$2, .srcIn),
      ),
    );
  }
}
