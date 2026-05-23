import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class GameVariantText extends StatelessWidget {
  const GameVariantText({super.key, required this.variant});

  final GameVariant variant;

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;

    return Text(switch (variant) {
      .antiChess => t.gameVariant_antiChess,
      .atomic => t.gameVariant_atomic,
      .chess960 => t.gameVariant_chess960,
      .classic => t.gameVariant_classic,
      .crazyHouse => t.gameVariant_crazyHouse,
      .horde => t.gameVariant_horde,
      .kingOfTheHill => t.gameVariant_kingOfTheHill,
      .racingKings => t.gameVariant_racingKings,
      .threeCheck => t.gameVariant_threeCheck,
    });
  }
}
