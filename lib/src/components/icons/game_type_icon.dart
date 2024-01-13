import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameTypeIcon extends StatelessWidget {
  const GameTypeIcon({
    super.key,
    required this.gameType,
    this.color,
    this.size = 20,
  });

  final GameType gameType;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (gameType) {
      GameType.antiChess => 'ic_anti.svg',
      GameType.atomic => 'ic_atomic.svg',
      GameType.blitz => 'ic_blitz.svg',
      GameType.chess360 => 'ic_360.svg',
      GameType.classic => 'ic_classic.svg',
      GameType.crazyHouse => 'ic_crazy.svg',
      GameType.horde => 'ic_horde.svg',
      GameType.kingOfTheHill => 'ic_kinghill.svg',
      GameType.racingKings => 'ic_racing.svg',
      GameType.rapid => 'ic_rapid.svg',
      GameType.threeCheck => 'ic_3check.svg',
      GameType.ultraBullet => 'ic_ultrabullet.svg',
    };

    return SizedBox(
      height: size,
      width: size,
      child: SvgPicture.asset(
        'assets/svg/$fileName',
        colorFilter: color != null
            ? const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              )
            : null,
      ),
    );
  }
}
