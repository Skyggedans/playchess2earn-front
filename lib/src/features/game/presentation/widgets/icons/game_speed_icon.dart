import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_speed.dart';

class GameSpeedIcon extends StatelessWidget {
  const GameSpeedIcon({
    super.key,
    required this._speed,
    this._color,
    this._size = 20,
  });

  final GameSpeed _speed;
  final Color? _color;
  final double? _size;

  @override
  Widget build(BuildContext context) {
    final fileName = switch (_speed) {
      .bullet => 'ic_bullet.svg',
      .ultraBullet => 'ic_ultrabullet.svg',
      .blitz => 'ic_blitz.svg',
      .rapid => 'ic_rapid.svg',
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
