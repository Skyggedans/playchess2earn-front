import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';

class GameVariantIcon extends StatelessWidget {
  const GameVariantIcon({
    super.key,
    required this.variant,
    this.color,
    this.size = 20,
  });

  final GameVariant variant;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (variant) {
      GameVariant.antiChess => 'ic_anti.svg',
      GameVariant.atomic => 'ic_atomic.svg',
      GameVariant.chess960 => 'ic_360.svg',
      GameVariant.classic => 'ic_classic.svg',
      GameVariant.crazyHouse => 'ic_crazy.svg',
      GameVariant.horde => 'ic_horde.svg',
      GameVariant.kingOfTheHill => 'ic_kinghill.svg',
      GameVariant.racingKings => 'ic_racing.svg',
      GameVariant.threeCheck => 'ic_3check.svg',
    };

    return SizedBox(
      height: size,
      width: size,
      child: SvgPicture.asset(
        'assets/svg/$fileName',
        colorFilter: ColorFilter.mode(
          color ?? context.iconTheme.color ?? context.colorSchemePrimary,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
