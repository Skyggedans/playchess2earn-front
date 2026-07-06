import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

class GameVariantIcon extends StatelessWidget {
  const GameVariantIcon({
    super.key,
    required this._variant,
    this._color,
    this._size = 20,
  });

  final GameVariant _variant;
  final Color? _color;
  final double? _size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (_variant) {
      .antiChess => 'ic_anti.svg',
      .atomic => 'ic_atomic.svg',
      .chess960 => 'ic_360.svg',
      .classic => 'ic_classic.svg',
      .crazyHouse => 'ic_crazy.svg',
      .horde => 'ic_horde.svg',
      .kingOfTheHill => 'ic_kinghill.svg',
      .racingKings => 'ic_racing.svg',
      .threeCheck => 'ic_3check.svg',
    };

    return SizedBox(
      height: _size,
      width: _size,
      child: SvgPicture.asset(
        'assets/svg/$fileName',
        colorFilter: ColorFilter.mode(
          _color ?? context.iconTheme.color ?? context.colorSchemePrimary,
          .srcIn,
        ),
      ),
    );
  }
}
