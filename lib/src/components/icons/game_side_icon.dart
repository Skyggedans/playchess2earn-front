import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameSideIcon extends StatelessWidget {
  const GameSideIcon({
    super.key,
    required this.gameSide,
  });

  final GameSideSelection gameSide;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/${switch (gameSide) {
        GameSideSelection.black => 'playb.svg',
        GameSideSelection.white => 'playw.svg',
        GameSideSelection.random => 'playr.svg',
      }}',
      height: 40,
      width: 40,
    );
  }
}
