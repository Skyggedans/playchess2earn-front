import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The speed bucket's glyph, in its schedule tone.
///
/// A tournaments-local widget rather than the game module's `GameSpeedIcon`:
/// that one is keyed on [GameSpeed], which has no `classical` member, and the
/// schedule is colour-coded by bucket in a way the in-game icon is not.
class SpeedGlyph extends StatelessWidget {
  const SpeedGlyph({super.key, required this._speed, this._size = 18});

  final GameSpeedClass _speed;
  final double _size;

  @override
  Widget build(BuildContext context) {
    return Icon(iconFor(_speed), size: _size, color: speedTone(_speed));
  }

  static IconData iconFor(GameSpeedClass speed) => switch (speed) {
    .bullet => Icons.bolt_rounded,
    .blitz => Icons.local_fire_department_rounded,
    .rapid => Icons.timer_rounded,
    .classical => Icons.hourglass_bottom_rounded,
  };
}
