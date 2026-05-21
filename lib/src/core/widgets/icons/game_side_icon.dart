import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';

class GameSideIcon extends StatelessWidget {
  const GameSideIcon({super.key, required this.side});

  final GameSideSelection side;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/${switch (side) {
        GameSideSelection.black => 'playb.svg',
        GameSideSelection.white => 'playw.svg',
        GameSideSelection.random => 'playr.svg',
      }}',
      height: 40,
      width: 40,
    );
  }
}
