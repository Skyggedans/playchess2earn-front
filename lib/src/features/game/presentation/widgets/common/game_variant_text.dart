import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

class GameVariantText extends StatelessWidget {
  const GameVariantText({super.key, required this._variant});

  final GameVariant _variant;

  @override
  Widget build(BuildContext context) {
    final t = context.t;

    return Text(switch (_variant) {
      .antiChess => t.game.gameVariant.antiChess,
      .atomic => t.game.gameVariant.atomic,
      .chess960 => t.game.gameVariant.chess960,
      .classic => t.game.gameVariant.classic,
      .crazyHouse => t.game.gameVariant.crazyHouse,
      .horde => t.game.gameVariant.horde,
      .kingOfTheHill => t.game.gameVariant.kingOfTheHill,
      .racingKings => t.game.gameVariant.racingKings,
      .threeCheck => t.game.gameVariant.threeCheck,
    });
  }
}
