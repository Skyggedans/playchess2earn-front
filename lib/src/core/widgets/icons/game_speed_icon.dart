import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_speed.dart';

class GameSpeedIcon extends StatelessWidget {
  const GameSpeedIcon({
    super.key,
    required this.speed,
    this.color,
    this.size = 20,
  });

  final GameSpeed speed;
  final Color? color;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (speed) {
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
        colorFilter: ColorFilter.mode(
          color ?? context.iconTheme.color ?? context.colorSchemePrimary,
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
