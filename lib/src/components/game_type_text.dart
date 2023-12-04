import 'package:flutter/material.dart';
import 'package:playchess2earn/src/types/types.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameTypeText extends StatelessWidget {
  const GameTypeText({
    super.key,
    required this.gameType,
  });

  final GameType gameType;

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;

    return Text(switch (gameType) {
      GameType.antiChess => t.gameType$antiChess,
      GameType.atomic => t.gameType$atomic,
      GameType.blitz => t.gameType$blitz,
      GameType.chess360 => t.gameType$chess360,
      GameType.classic => t.gameType$classic,
      GameType.crazyHouse => t.gameType$crazyHouse,
      GameType.horde => t.gameType$horde,
      GameType.kingOfTheHill => t.gameType$kingOfTheHill,
      GameType.racingKings => t.gameType$racingKings,
      GameType.rapid => t.gameType$rapid,
      GameType.threeCheck => t.gameType$threeCheck,
      GameType.ultraBullet => t.gameType$ultraBullet,
    });
  }
}
