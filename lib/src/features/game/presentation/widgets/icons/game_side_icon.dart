import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';

class GameSideIcon extends StatelessWidget {
  const GameSideIcon({super.key, required this._side});

  final GameSideSelection _side;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/svg/${switch (_side) {
        .black => 'playb.svg',
        .white => 'playw.svg',
        .random => 'playr.svg',
      }}',
      height: 40,
      width: 40,
    );
  }
}
