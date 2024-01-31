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
      GameRating.bullet => 'ic_bullet.svg',
      GameRating.ultraBullet => 'ic_ultrabullet.svg',
      GameRating.blitz => 'ic_blitz.svg',
      GameRating.rapid => 'ic_rapid.svg',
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
