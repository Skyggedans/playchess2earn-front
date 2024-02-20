import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class GameSpeedIcon extends StatelessWidget {
  const GameSpeedIcon({
    super.key,
    required this.gameSpeed,
    this.color,
    this.size = 20,
  });

  final GameSpeed gameSpeed;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (gameSpeed) {
      GameSpeed.bullet => 'ic_bullet.svg',
      GameSpeed.ultraBullet => 'ic_ultrabullet.svg',
      GameSpeed.blitz => 'ic_blitz.svg',
      GameSpeed.rapid => 'ic_rapid.svg',
    };

    return SizedBox(
      height: size,
      width: size,
      child: SvgPicture.asset(
        'assets/svg/$fileName',
        colorFilter:
            color != null ? ColorFilter.mode(color!, BlendMode.srcIn) : null,
      ),
    );
  }
}
