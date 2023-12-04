import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/types/types.dart';

class GameSideIcon extends StatelessWidget {
  const GameSideIcon({
    super.key,
    required this.gameSide,
  });

  final GameSide gameSide;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/${switch (gameSide) {
        GameSide.black => 'playb.svg',
        GameSide.white => 'playw.svg',
        GameSide.blackWhite => 'playbw.svg',
        GameSide.random => 'playr.svg',
      }}',
      height: 40,
      width: 40,
    );
  }
}
