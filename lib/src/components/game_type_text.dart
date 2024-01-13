import 'package:flutter/material.dart';
import 'package:playchess2earn/src/enums/enums.dart';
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
      GameType.antiChess => t.gameType_antiChess,
      GameType.atomic => t.gameType_atomic,
      GameType.blitz => t.gameType_blitz,
      GameType.chess360 => t.gameType_chess360,
      GameType.classic => t.gameType_classic,
      GameType.crazyHouse => t.gameType_crazyHouse,
      GameType.horde => t.gameType_horde,
      GameType.kingOfTheHill => t.gameType_kingOfTheHill,
      GameType.racingKings => t.gameType_racingKings,
      GameType.rapid => t.gameType_rapid,
      GameType.threeCheck => t.gameType_threeCheck,
      GameType.ultraBullet => t.gameType_ultraBullet,
    });
  }
}
