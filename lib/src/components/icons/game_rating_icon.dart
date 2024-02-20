import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameRatingIcon extends StatelessWidget {
  const GameRatingIcon({
    super.key,
    required this.gameRating,
    this.color,
    this.size = 20,
  });

  final GameRating gameRating;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (gameRating) {
      GameRating.casual => 'casual.svg',
      GameRating.rated => 'rated.svg',
    };

    return SvgPicture.asset(
      'assets/svg/$fileName',
      height: size,
      width: size,
      colorFilter:
          color != null ? ColorFilter.mode(color!, BlendMode.srcIn) : null,
    );
  }
}
