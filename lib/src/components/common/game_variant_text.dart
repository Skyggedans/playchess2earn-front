import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class GameVariantText extends StatelessWidget {
  const GameVariantText({
    super.key,
    required this.variant,
  });

  final GameVariant variant;

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;

    return Text(
      switch (variant) {
        GameVariant.antiChess => t.gameVariant_antiChess,
        GameVariant.atomic => t.gameVariant_atomic,
        GameVariant.chess360 => t.gameVariant_chess360,
        GameVariant.classic => t.gameVariant_classic,
        GameVariant.crazyHouse => t.gameVariant_crazyHouse,
        GameVariant.horde => t.gameVariant_horde,
        GameVariant.kingOfTheHill => t.gameVariant_kingOfTheHill,
        GameVariant.racingKings => t.gameVariant_racingKings,
        GameVariant.threeCheck => t.gameVariant_threeCheck,
      },
      style: context.bodyMediumTextStyle!.copyWith(
        color: Colors.white,
      ),
    );
  }
}
